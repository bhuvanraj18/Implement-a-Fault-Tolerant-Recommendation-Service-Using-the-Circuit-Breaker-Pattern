#!/bin/bash

BASE_URL="http://localhost:8080"
USER_SVC="user-profile"
CONTENT_SVC="content"

echo "Waiting for services to be healthy..."
sleep 10 # Give a bit of time for initial startup if needed, though healthchecks handle depends_on

reset_states() {
    curl -s -X POST "$BASE_URL/simulate/$USER_SVC/normal" > /dev/null
    curl -s -X POST "$BASE_URL/simulate/$CONTENT_SVC/normal" > /dev/null
    # We can't easily reset CB state without restarting or waiting, but for now we assume we start fresh or wait enough.
    # A real admin endpoint to reset CB would be nice, but not required.
    # We will just rely on flows being sequential.
}

echo "1. Testing Normal Flow..."
reset_states
RESP=$(curl -s "$BASE_URL/recommendations/1")
if echo "$RESP" | grep -q "Inception"; then
    echo "✅ Normal flow passed"
else
    echo "❌ Normal flow failed: $RESP"
fi

echo "2. Testing Timeout Circuit Breaker (User Service)..."
# Trigger 5 timeouts
curl -s -X POST "$BASE_URL/simulate/$USER_SVC/slow" > /dev/null
echo "Sending 5 slow requests..."
for i in {1..5}; do
    curl -s "$BASE_URL/recommendations/1" > /dev/null
done

# 6th request should fail fast (fallback)
START=$(date +%s%N)
RESP=$(curl -s "$BASE_URL/recommendations/1")
END=$(date +%s%N)
DURATION=$((($END - $START)/1000000)) # ms

if echo "$RESP" | grep -q "fallback_triggered_for"; then
    echo "✅ Fallback triggered"
else
    echo "❌ Fallback NOT triggered: $RESP"
fi

if [ $DURATION -lt 500 ]; then
    echo "✅ Fail-fast verified (Duration: ${DURATION}ms)"
else
    echo "❌ Response too slow for fail-fast (Duration: ${DURATION}ms)"
fi

echo "Checking Metrics for OPEN state..."
METRICS=$(curl -s "$BASE_URL/metrics/circuit-breakers")
if echo "$METRICS" | grep -q "\"state\":\"OPEN\""; then
    echo "✅ Circuit Breaker State is OPEN"
else
    echo "❌ Circuit Breaker State is NOT OPEN: $METRICS"
fi

echo "3. Testing Double Fallback (Both Services Fail)..."
curl -s -X POST "$BASE_URL/simulate/$CONTENT_SVC/fail" > /dev/null
# User service is already OPEN from previous test.
# Content service is now FAILING.
# Send requests to trip Content CB (needs 5 failures if we use failure rate logic logic, wait, requirement 6 is failure rate)
# Requirement 6: "50% failure rate over 10 requests".
# So we need to send at least 10 requests.
echo "Tripping Content Service Breaker..."
for i in {1..10}; do
    curl -s "$BASE_URL/recommendations/1" > /dev/null
done

RESP=$(curl -s "$BASE_URL/recommendations/1")
if echo "$RESP" | grep -q "trending"; then
    echo "✅ Double Fallback (Trending) verified"
else
    echo "❌ Double Fallback NOT verified: $RESP"
fi

echo "4. Testing Half-Open Recovery..."
# We need to wait 30 seconds for User Service to go Half-Open.
echo "Waiting 30 seconds for Open State duration..."
sleep 31

# Reset User Service to Normal
curl -s -X POST "$BASE_URL/simulate/$USER_SVC/normal" > /dev/null

# Request 1 (Trial)
echo "Sending Trial Request 1..."
RESP=$(curl -s "$BASE_URL/recommendations/1")
if echo "$RESP" | grep -q "Inception"; then
     echo "✅ Trial request 1 passed"
else
     echo "❌ Trial request 1 failed: $RESP"
fi

# We need 3 successes to close.
curl -s "$BASE_URL/recommendations/1" > /dev/null
curl -s "$BASE_URL/recommendations/1" > /dev/null

echo "Checking Metrics for CLOSED state..."
METRICS=$(curl -s "$BASE_URL/metrics/circuit-breakers")
if echo "$METRICS" | grep userProfileCircuitBreaker | grep -q "\"state\":\"CLOSED\""; then
    echo "✅ User Circuit Breaker recovered to CLOSED"
else
    echo "❌ User Circuit Breaker NOT CLOSED: $METRICS"
fi

echo "Done."
