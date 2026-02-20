package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
)

type Movie struct {
	MovieID int    `json:"movieId"`
	Title   string `json:"title"`
}

type TrendingResponse struct {
	Trending []Movie `json:"trending"`
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8083"
	}

	http.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		w.Write([]byte("OK"))
	})

	http.HandleFunc("/trending", getTrending)

	log.Printf("Trending Service starting on port %s", port)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}

func getTrending(w http.ResponseWriter, r *http.Request) {
	// Trending service is reliable and just returns static data
	movies := []Movie{
		{99, "Trending Movie 1"},
		{98, "Trending Movie 2"},
		{97, "Trending Movie 3"},
	}

	resp := TrendingResponse{Trending: movies}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(resp)
}
