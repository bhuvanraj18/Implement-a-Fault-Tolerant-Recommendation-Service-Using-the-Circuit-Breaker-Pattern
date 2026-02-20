package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
	"sync"
	"time"
)

type SimulationState struct {
	Behavior string `json:"behavior"` // "normal", "slow", "fail"
	mu       sync.Mutex
}

var state = SimulationState{Behavior: "normal"}

// Data structures
type UserPreferences struct {
	UserID      string   `json:"userId"`
	Preferences []string `json:"preferences"`
}

type SimulationRequest struct {
	Behavior string `json:"behavior"`
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8081"
	}

	http.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		w.Write([]byte("OK"))
	})

	http.HandleFunc("/user/", getUserProfile)
	http.HandleFunc("/simulate", handleSimulate)

	log.Printf("User Profile Service starting on port %s", port)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}

func getUserProfile(w http.ResponseWriter, r *http.Request) {
	state.mu.Lock()
	behavior := state.Behavior
	state.mu.Unlock()

	log.Printf("Handling request with behavior: %s", behavior)

	switch behavior {
	case "slow":
		time.Sleep(3 * time.Second)
	case "fail":
		w.WriteHeader(http.StatusInternalServerError)
		return
	}

	// Normal behavior
	userID := r.URL.Path[len("/user/"):]
	if userID == "" {
		http.Error(w, "User ID required", http.StatusBadRequest)
		return
	}

	profile := UserPreferences{
		UserID:      userID,
		Preferences: []string{"Action", "Sci-Fi"},
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(profile)
}

func handleSimulate(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}

	var req SimulationRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}

	if req.Behavior != "normal" && req.Behavior != "slow" && req.Behavior != "fail" {
		http.Error(w, "Invalid behavior", http.StatusBadRequest)
		return
	}

	state.mu.Lock()
	state.Behavior = req.Behavior
	state.mu.Unlock()

	log.Printf("Simulation behavior updated to: %s", req.Behavior)
	w.WriteHeader(http.StatusOK)
}
