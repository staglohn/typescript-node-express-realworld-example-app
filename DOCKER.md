# Docker Deployment Guide

## Overview

This document provides instructions for building and running the RealWorld API application in a Docker container.

## Application Details

- **Application Name:** RealWorld API (TypeScript Node.js Express)
- **Base Image:** Amazon Linux 2023
- **Runtime:** Node.js 20.20.1
- **Framework:** Express.js with TypeScript
- **Port:** 3000
- **User:** appuser (non-root)

## Prerequisites

- Docker installed and running
- MongoDB instance accessible from the container
- Required environment variables configured

## Building the Docker Image

```bash
docker build -t realworld-api .
```

The build process:
1. Installs Node.js 20 and system dependencies
2. Copies package files and installs production dependencies
3. Copies TypeScript source code
4. Compiles TypeScript to JavaScript in the `build/` directory
5. Removes development dependencies
6. Runs as non-root user `appuser`

## Running the Container

### Basic Run Command

```bash
docker run -p 3000:3000 \
  -e DB_HOST=<mongodb-host> \
  -e DB_NAME=<database-name> \
  -e DB_USER=<username> \
  -e DB_USER_PWD=<password> \
  -e JWT_SECRET=<your-jwt-secret> \
  -e SESSION_SECRET=<your-session-secret> \
  realworld-api
```

### Run with All Environment Variables

```bash
docker run -p 3000:3000 \
  -e APP_ENV=production \
  -e APP_PORT=3000 \
  -e SESSION_SECRET=<your-session-secret> \
  -e JWT_SECRET=<your-jwt-secret> \
  -e DB_NAME=conduit \
  -e DB_HOST=<mongodb-host> \
  -e DB_PORT=27017 \
  -e DB_USER=<username> \
  -e DB_USER_PWD=<password> \
  realworld-api
```

### Run with Docker Compose (Example)

```yaml
version: '3'
services:
  api:
    image: realworld-api
    ports:
      - "3000:3000"
    environment:
      - APP_ENV=production
      - APP_PORT=3000
      - SESSION_SECRET=${SESSION_SECRET}
      - JWT_SECRET=${JWT_SECRET}
      - DB_NAME=conduit
      - DB_HOST=mongodb
      - DB_PORT=27017
      - DB_USER=${DB_USER}
      - DB_USER_PWD=${DB_USER_PWD}
    depends_on:
      - mongodb
  
  mongodb:
    image: mongo:latest
    ports:
      - "27017:27017"
    environment:
      - MONGO_INITDB_ROOT_USERNAME=${DB_USER}
      - MONGO_INITDB_ROOT_PASSWORD=${DB_USER_PWD}
    volumes:
      - mongodb_data:/data/db

volumes:
  mongodb_data:
```

## Environment Variables

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `SESSION_SECRET` | Secret key for express-session cookie signing | `your-random-secret-key-here` |
| `JWT_SECRET` | Secret key for JWT token signing and verification | `your-jwt-secret-key-here` |
| `DB_NAME` | MongoDB database name | `conduit` |
| `DB_HOST` | MongoDB server hostname or IP address | `mongodb` or `10.0.1.50` |
| `DB_USER` | MongoDB authentication username | `apiuser` |
| `DB_USER_PWD` | MongoDB authentication password | `secure-password` |

### Optional Variables (with defaults)

| Variable | Description | Default |
|----------|-------------|---------|
| `APP_ENV` | Application environment (dev/stage/production) | `dev` |
| `APP_PORT` | Port for the Express server | `3000` |
| `DB_PORT` | MongoDB server port | `27017` |

## Secret Management

⚠️ **Security Best Practices:**

For production deployments, **DO NOT** hardcode secrets in environment variables or configuration files. Use secure secret management services:

### AWS ECS
Use [AWS Secrets Manager integration with ECS](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/secrets-envvar-secrets-manager.html):

```json
{
  "containerDefinitions": [{
    "secrets": [
      {
        "name": "JWT_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account-id:secret:jwt-secret"
      },
      {
        "name": "SESSION_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account-id:secret:session-secret"
      },
      {
        "name": "DB_USER_PWD",
        "valueFrom": "arn:aws:secretsmanager:region:account-id:secret:db-password"
      }
    ]
  }]
}
```

### AWS EKS
Use [AWS Secrets Manager or KMS encryption](https://docs.aws.amazon.com/eks/latest/userguide/security-k8s.html):

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: realworld-secrets
type: Opaque
data:
  jwt-secret: <base64-encoded-value>
  session-secret: <base64-encoded-value>
  db-password: <base64-encoded-value>
```

## External Dependencies

### MongoDB Database (Required)

The application requires a MongoDB instance to function. The application will:
- Attempt to connect to MongoDB on startup
- Log connection errors if MongoDB is unavailable
- Continue running but API requests will fail without database connectivity

**MongoDB Connection String Format:**
```
mongodb://<DB_USER>:<DB_USER_PWD>@<DB_HOST>:<DB_PORT>/<DB_NAME>
```

**Connection Settings:**
- Connection timeout: 10 seconds
- Socket timeout: 45 seconds
- Connection pool size: 10

## Health Checks

The application exposes an HTTP server on port 3000. You can verify the application is running:

```bash
curl http://localhost:3000/api
```

For container orchestration platforms, configure health checks:

### Docker Health Check
```dockerfile
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
  CMD curl -f http://localhost:3000/api || exit 1
```

### ECS Health Check
```json
{
  "healthCheck": {
    "command": ["CMD-SHELL", "curl -f http://localhost:3000/api || exit 1"],
    "interval": 30,
    "timeout": 5,
    "retries": 3,
    "startPeriod": 40
  }
}
```

### Kubernetes Liveness/Readiness Probe
```yaml
livenessProbe:
  httpGet:
    path: /api
    port: 3000
  initialDelaySeconds: 40
  periodSeconds: 30
  timeoutSeconds: 5
  failureThreshold: 3

readinessProbe:
  httpGet:
    path: /api
    port: 3000
  initialDelaySeconds: 10
  periodSeconds: 10
  timeoutSeconds: 5
  failureThreshold: 3
```

## Logging

The application logs are sent to stdout/stderr in JSON format for container compatibility:

```json
{
  "message": "server running on port : 3000",
  "level": "info",
  "timestamp": "2026-04-02T17:56:34.565Z"
}
```

**Log Levels:**
- `debug` - Detailed debugging information (APP_ENV=dev)
- `info` - General informational messages
- `warn` - Warning messages (APP_ENV=production)
- `error` - Error messages and stack traces

View logs:
```bash
docker logs <container-id>
docker logs -f <container-id>  # Follow logs
```

## Troubleshooting

### Container Fails to Start

1. **Check environment variables:**
   ```bash
   docker inspect <container-id> | grep -A 20 Env
   ```

2. **View container logs:**
   ```bash
   docker logs <container-id>
   ```

3. **Verify MongoDB connectivity:**
   - Ensure MongoDB is running and accessible
   - Check network connectivity between containers
   - Verify MongoDB credentials are correct

### MongoDB Connection Errors

If you see errors like:
```
Mongoose default connection error: MongooseServerSelectionError
```

**Solutions:**
- Verify `DB_HOST` points to the correct MongoDB instance
- Ensure MongoDB is running and accepting connections
- Check firewall rules and security groups
- Verify MongoDB authentication credentials
- For Docker Compose, ensure the `depends_on` is configured

### Port Already in Use

If port 3000 is already in use:
```bash
docker run -p 8080:3000 ...  # Map to different host port
```

### Permission Errors

The application runs as non-root user `appuser`. If you encounter permission issues:
- Ensure mounted volumes have correct permissions
- Check that the application doesn't require root privileges

## API Endpoints

Once running, the API is available at `http://localhost:3000/api`

Key endpoints:
- `POST /api/users` - User registration
- `POST /api/users/login` - User login
- `GET /api/articles` - List articles
- `POST /api/articles` - Create article (authenticated)
- `GET /api/profiles/:username` - Get user profile
- `GET /api/tags` - Get tags

For complete API documentation, see the [RealWorld API Spec](https://github.com/gothinkster/realworld/tree/master/api).

## Security Considerations

1. **Never commit secrets** to version control
2. **Use secret management services** in production (AWS Secrets Manager, HashiCorp Vault, etc.)
3. **Rotate secrets regularly** (JWT_SECRET, SESSION_SECRET, database passwords)
4. **Use TLS/SSL** for production deployments
5. **Keep dependencies updated** to patch security vulnerabilities
6. **Run as non-root user** (already configured as `appuser`)
7. **Implement rate limiting** for API endpoints
8. **Use strong, randomly generated secrets** (minimum 32 characters)

## Performance Tuning

### Node.js Memory Limits

For production deployments, set Node.js memory limits:

```bash
docker run -e NODE_OPTIONS="--max-old-space-size=2048" ...
```

### MongoDB Connection Pool

The application uses a connection pool size of 10. Adjust in `src/database/index.ts` if needed for high-traffic scenarios.

### Container Resources

Recommended resource limits:
- **Memory:** 512MB minimum, 1GB recommended
- **CPU:** 0.5 vCPU minimum, 1 vCPU recommended

Docker run with limits:
```bash
docker run --memory=1g --cpus=1 ...
```

## Support

For issues related to:
- **Application code:** See the [GitHub repository](https://github.com/skopekreep/typescript-node-express-realworld-example-app)
- **RealWorld spec:** See [RealWorld documentation](https://github.com/gothinkster/realworld)
- **Docker:** See [Docker documentation](https://docs.docker.com/)
- **AWS deployment:** See [AWS documentation](https://docs.aws.amazon.com/)
