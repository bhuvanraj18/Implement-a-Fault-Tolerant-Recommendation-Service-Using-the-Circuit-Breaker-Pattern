# Fault-Tolerant Recommendation Service

A robust, microservices-based movie recommendation system demonstrating the **Circuit Breaker** pattern for fault tolerance. This project showcases how to prevent cascading failures in distributed systems using Go.

## 🚀 Features

-   **Circuit Breaker Pattern**: Protects the main service from failing dependencies with custom logic for state transitions (CLOSED, OPEN, HALF-OPEN).
-   **Graceful Degradation**: Seamlessly falls back to default responses or alternative services when primary dependencies fail.
-   **Resilience Testing**: Built-in simulation endpoints to trigger timeouts, errors, and slow responses to verify fault tolerance.
-   **Containerization**: Fully Dockerized architecture orchestrated with Docker Compose.
-   **Observability**: Metrics endpoint to monitor circuit breaker states and failure rates.

## 🏗 Architecture

The system consists of four microservices:

1.  **Recommendation Service** (Core): The main API that orchestrates calls to user and content services. Implementation includes a custom Circuit Breaker.
2.  **User Profile Service** (Mock): Simulates user data retrieval. Can be toggled to fail or timeout.
3.  **Content Service** (Mock): Simulates movie metadata retrieval. Can be toggled to fail or timeout.
4.  **Trending Service** (Fallback): A reliable service providing generic trending movies when other services are down.

## 🛠 Tech Stack

-   **Language**: Go (Golang)
-   **Containerization**: Docker, Docker Compose
-   **Resilience**: Custom Circuit Breaker implementation

## 🚦 Getting Started

### Prerequisites

-   Docker & Docker Compose installed

### Run the Application

```bash
docker-compose up --build
```

The services will be available at:

-   **Recommendation API**: `http://localhost:8080`
-   **User Profile Service**: `http://localhost:8081` (Internal)
-   **Content Service**: `http://localhost:8082` (Internal)
-   **Trending Service**: `http://localhost:8083` (Internal)

## 🧪 Testing & Verification

### key Endpoints

-   `GET /recommendations/{userId}`: Get recommendations.
-   `POST /simulate/{service}/{behavior}`: Control dependency behavior.
    -   `service`: `user-profile` | `content`
    -   `behavior`: `normal` | `slow` | `fail`
-   `GET /metrics/circuit-breakers`: View circuit breaker stats.

### Verify Circuit Breaker

**Note for Windows Users**: The commands below use `#` for comments, which works in Bash/PowerShell. In CMD, use `REM` instead or omit the comments.

**Note:** The application now runs on port **8081** to avoid conflicts.

1.  **Normal State**:
    ```bash
    curl http://localhost:8081/recommendations/1
    ```
2.  **Trigger Timeout (Open Circuit)**:
    ```bash
    curl -X POST http://localhost:8081/simulate/user-profile/slow
    # Run 5 times to trip the breaker
    for i in {1..6}; do curl http://localhost:8081/recommendations/1; done
    ```
    *Windows CMD:*
    ```cmd
    curl -X POST http://localhost:8081/simulate/user-profile/slow
    REM Run this loop or manually execute curl 6 times
    for /l %i in (1,1,6) do curl http://localhost:8081/recommendations/1
    ```
    The 6th request should fail fast (fallback).
3.  **Check Metrics**:
    ```bash
    curl http://localhost:8081/metrics/circuit-breakers
    ```

## 📜 Configuration

Configuration is managed via environment variables (see `.env.example`).
Ensure you create a `.env` file from the example:
```bash
cp .env.example .env
# Windows CMD: copy .env.example .env
```
Updated to avoid port conflict: `API_PORT=8081`

## 🔧 Build Notes

-   **Build Fix**: Removed unused Go imports (`fmt`, `context`, `io`) to resolve build failures.
-   **Port Conflict**: Changed default external port to `8081` to avoid `bind:8080` errors on some systems.
[main dc5cf84] test: add linux verification scriptecho.
 1 file changed, 82 insertions(+)
 create mode 100644 verify_requirements.bat
