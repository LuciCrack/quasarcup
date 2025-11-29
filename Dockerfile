# BUILD STAGE
FROM rust:latest AS builder

ENV SQLX_OFFLINE=true

WORKDIR /app

# Copy source code
COPY . .

# Build application
WORKDIR /app/backend
RUN cargo build --release


# RUNTIME
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y sqlite3 && rm -rf /var/lib/apt/lists/*

# Create app directory and user
RUN groupadd -r appuser -g 1001 && useradd -r -u 1001 -g appuser appuser

WORKDIR /app

# Copy application and migrations
COPY --from=builder /app/target/release/backend ./backend/.
COPY --from=builder /app/backend/migrations ./migrations
COPY --from=builder /app/frontend ./frontend

# Create data directory with proper permissions
RUN mkdir -p /app/data && \
    chown -R appuser:appuser /app && \
    chown -R appuser:appuser /app/data && \
    chmod 755 /app && \
    chmod 755 /app/data

USER appuser

# Initialize an empty SQLite database
RUN sqlite3 /app/data/quasarcup.db "VACUUM;" && \
    chmod 755 /app/data/quasarcup.db

# RUN
CMD ["./backend/backend"]
