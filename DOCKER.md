# Docker Deployment Guide - RealWorld API

This document provides instructions for building and running the containerized RealWorld API application.

## Overview

This is a TypeScript Node.js Express application that provides a RESTful API following the RealWorld specification. The application includes:
- User authentication with JWT tokens
- Article CRUD operations
- Comments system
- User profiles and social features (following, favorites)
- Tag management

## Prerequisites

- Docker installed on your system
- MongoDB database (required for application operation)
- Access to the application source code

## Building the Docker Image

Build the Docker image from the repository root:

```bash
docker build -t realworld-api:latest .
```

The build process:
1. Uses Amazon Linux 2023 as the base image
2. Installs Node.js 18 (LTS)
3. Installs production dependencies via npm
4. Compiles TypeScript to JavaScript
5. Removes development dependencies and source files
6. Runs as non-root user `appuser`

**Build time:** Approximately 1-2 minutes

## Environment Variables

The application requires the following environment variables:

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `DB_HOST` | MongoDB server hostname or IP address | `mongodb.example.com` or `10.0.1.50` |
| `DB_NAME` | MongoDB database name | `conduit` |
| `DB_USER` | MongoDB authentication username | `api_user` |
| `DB_USER_PWD` | MongoDB authentication password (secret) | `your-secure-password` |
| `SESSION_SECRET` | Express session cookie signing secret (secret) | `your-session-secret-key` |
| `JWT_SECRET` | JWT token signing and verification secret (secret) | `your-jwt-secret-key` |

### Optional Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `APP_ENV` | `dev` | Application environment: `dev`, `stage`, or `production` |
| `APP_PORT` | `3000` | Port number for the Express server |
| `DB_PORT` | `27017` | MongoDB server port |

### Secret Management

⚠️ **Security Best Practice:** Do NOT hardcode secrets in environment variables or configuration files.

**Recommended approaches:**

- **AWS ECS:** Use [AWS Secrets Manager integration](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/secrets-envvar-secrets-manager.html) to inject secrets at runtime
- **AWS EKS:** Use [AWS Secrets Manager](https://docs.aws.amazon.com/eks/latest/userguide/security-k8s.html) or KMS encryption for secret management
- **Docker Compose:** Use Docker secrets or external secret management tools

## Running the Container

### Basic Run Command

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  -e DB_HOST=your-mongodb-host \
  -e DB_NAME=conduit \
  -e DB_USER=your-db-user \
  -e DB_USER_PWD=your-db-password \
  -e SESSION_SECRET=your-session-secret \
  -e JWT_SECRET=your-jwt-secret \
  realworld-api:latest
```

### Run with All Options

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  -e APP_ENV=production \
  -e APP_PORT=3000 \
  -e DB_HOST=mongodb.example.com \
  -e DB_PORT=27017 \
  -e DB_NAME=conduit \
  -e DB_USER=api_user \
  -e DB_USER_PWD=secure-password \
  -e SESSION_SECRET=your-session-secret-key \
  -e JWT_SECRET=your-jwt-secret-key \
  --restart unless-stopped \
  realworld-api:latest
```

### Using Environment File

Create a `.env` file (do NOT commit this to version control):

```env
APP_ENV=production
APP_PORT=3000
DB_HOST=mongodb.example.com
DB_PORT=27017
DB_NAME=conduit
DB_USER=api_user
DB_USER_PWD=secure-password
SESSION_SECRET=your-session-secret-key
JWT_SECRET=your-jwt-secret-key
```

Run with environment file:

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  --env-file .env \
  realworld-api:latest
```

## MongoDB Setup

The application requires a MongoDB database. You can:

### Option 1: Use Existing MongoDB Instance

Point the `DB_HOST` environment variable to your existing MongoDB server.

### Option 2: Run MongoDB in Docker

```bash
# Create a network
docker network create realworld-network

# Run MongoDB
docker run -d \
  --name mongodb \
  --network realworld-network \
  -e MONGO_INITDB_ROOT_USERNAME=root \
  -e MONGO_INITDB_ROOT_PASSWORD=example \
  -v mongodb-data:/data/db \
  mongo:7

# Run the API
docker run -d \
  --name realworld-api \
  --network realworld-network \
  -p 3000:3000 \
  -e DB_HOST=mongodb \
  -e DB_PORT=27017 \
  -e DB_NAME=conduit \
  -e DB_USER=root \
  -e DB_USER_PWD=example \
  -e SESSION_SECRET=your-session-secret \
  -e JWT_SECRET=your-jwt-secret \
  realworld-api:latest
```

### Option 3: Use Docker Compose

See the included `docker-compose.yml` for a complete setup with MongoDB.

## Verifying the Deployment

### Check Container Status

```bash
docker ps | grep realworld-api
```

### View Logs

```bash
docker logs realworld-api
```

Expected output when running successfully:
```
info: server running on port : 3000
info: Mongoose default connection open to mongodb://...
```

### Test the API

```bash
# Health check (should return 404 for root, but confirms server is running)
curl http://localhost:3000/api

# Register a new user
curl -X POST http://localhost:3000/api/users \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "username": "testuser",
      "email": "test@example.com",
      "password": "password123"
    }
  }'

# Get tags
curl http://localhost:3000/api/tags
```

## Container Management

### Stop the Container

```bash
docker stop realworld-api
```

### Start the Container

```bash
docker start realworld-api
```

### Remove the Container

```bash
docker rm -f realworld-api
```

### View Resource Usage

```bash
docker stats realworld-api
```

## Exposed Ports

- **3000/tcp** - HTTP API port for Express.js REST API

## Health Check

The Dockerfile includes a built-in health check that:
- Runs every 30 seconds
- Has a 3-second timeout
- Allows 40 seconds for startup
- Retries 3 times before marking unhealthy

Check health status:
```bash
docker inspect --format='{{.State.Health.Status}}' realworld-api
```

## Troubleshooting

### Container Exits Immediately

Check logs for errors:
```bash
docker logs realworld-api
```

Common issues:
- Missing required environment variables
- MongoDB connection failure
- Port 3000 already in use

### MongoDB Connection Errors

Error: `MongooseServerSelectionError: connect ECONNREFUSED`

Solutions:
- Verify `DB_HOST` is correct and MongoDB is running
- Check network connectivity between containers
- Verify MongoDB authentication credentials
- Ensure MongoDB port (default 27017) is accessible

### Permission Errors

The application runs as non-root user `appuser` (UID/GID assigned by the system). If you encounter permission issues with mounted volumes, ensure the volume has appropriate permissions.

## Security Considerations

1. **Secrets Management:** Never hardcode secrets in Dockerfiles or commit `.env` files to version control
2. **Network Security:** Use Docker networks to isolate containers
3. **Image Scanning:** Regularly scan the image for vulnerabilities
4. **Updates:** Keep base images and dependencies updated
5. **Non-root User:** The container runs as `appuser`, not root

## Known Issues

⚠️ **Dependency Vulnerabilities:** The application has 25 known vulnerabilities in production dependencies (6 low, 5 moderate, 12 high, 2 critical). These are inherited from the original project's legacy dependencies. Consider updating to newer versions of:
- `mongoose` (currently 5.9.23)
- `express-jwt` (currently 6.0.0)
- `jsonwebtoken` (currently 8.5.1)
- Other outdated packages

Run `npm audit` in the source code to see detailed vulnerability reports.

## Production Deployment

For production deployments, consider:

1. **Container Orchestration:** Use AWS ECS, EKS, or similar platforms
2. **Load Balancing:** Place behind an Application Load Balancer
3. **Auto-scaling:** Configure based on CPU/memory metrics
4. **Monitoring:** Implement CloudWatch logs and metrics
5. **Secrets Management:** Use AWS Secrets Manager or Parameter Store
6. **Database:** Use managed MongoDB service (AWS DocumentDB, MongoDB Atlas)
7. **SSL/TLS:** Terminate SSL at the load balancer
8. **Environment Variables:** Set `APP_ENV=production` for production deployments

## API Documentation

The application implements the [RealWorld API specification](https://github.com/gothinkster/realworld/tree/master/api). Available endpoints:

- `POST /api/users` - Register user
- `POST /api/users/login` - Login user
- `GET /api/user` - Get current user
- `PUT /api/user` - Update user
- `GET /api/profiles/:username` - Get profile
- `POST /api/profiles/:username/follow` - Follow user
- `DELETE /api/profiles/:username/follow` - Unfollow user
- `GET /api/articles` - List articles
- `GET /api/articles/feed` - Get user feed
- `GET /api/articles/:slug` - Get article
- `POST /api/articles` - Create article
- `PUT /api/articles/:slug` - Update article
- `DELETE /api/articles/:slug` - Delete article
- `POST /api/articles/:slug/comments` - Add comment
- `GET /api/articles/:slug/comments` - Get comments
- `DELETE /api/articles/:slug/comments/:id` - Delete comment
- `POST /api/articles/:slug/favorite` - Favorite article
- `DELETE /api/articles/:slug/favorite` - Unfavorite article
- `GET /api/tags` - Get tags

## Support

For issues related to:
- **Application code:** Refer to the original repository
- **Containerization:** Review this documentation and Docker logs
- **AWS deployment:** Consult AWS documentation for ECS/EKS

## License

This application follows the license of the original RealWorld example project.
