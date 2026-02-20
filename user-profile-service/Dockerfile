FROM golang:1.21-alpine

WORKDIR /app

COPY go.mod ./
# COPY go.sum ./ # No dependencies yet
# RUN go mod download

COPY . .

RUN go build -o main .

EXPOSE 8081

CMD ["./main"]
