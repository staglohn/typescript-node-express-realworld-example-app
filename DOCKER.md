# Docker Deployment Guide

## RealWorld API - TypeScript Node.js Express Application

This document provides instructions for running the containerized RealWorld API application.

---

## 📦 Container Image

**Image Name:** `realworld-api`  
**Base Image:** Amazon Linux 2023  
**Runtime:** Node.js 18.20.8  
**Exposed Port:** 3000

---

## 🔧 Required Environment Variables

The following environment variables **must** be configured for the application to run:

### Database Configuration (Required)

| Variable | Description | Example |
|----------|-------------|---------|
| `DB_HOST` | MongoDB server hostname or IP address | `mongodb.example.com` or `10.0.1.50` |
| `DB_NAME` | MongoDB database name | `conduit` |
| `DB_USER` | MongoDB authentication username | `appuser` |
| `DB_USER_PWD` | MongoDB authentication password | `SecurePassword123!` |

### Security Configuration (Required)

| Variable | Description | Example |
|----------|-------------|---------|
| `SESSION_SECRET` | Secret key for Express session encryption | `your-random-session-secret-here` |
| `JWT_SECRET` | Secret key for JWT token signing and verification | `your-random-jwt-secret-here` |

### Optional Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| `APP_ENV` | `dev` | Application environment (`dev`, `stage`, or `production`) |
| `APP_PORT` | `3000` | Port number the application listens on |
| `DB_PORT` | `27017` | MongoDB server port number |
| `LOG_DIRECTORY` | `logs/` | Directory path for Winston log files |

---

## 🚀 Running the Container

### Basic Docker Run Command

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
  realworld-api
```

### Using Environment File

Create a `.env` file with your configuration:

```env
APP_ENV=production
APP_PORT=3000
SESSION_SECRET=your-random-session-secret-here
JWT_SECRET=your-random-jwt-secret-here
DB_NAME=conduit
DB_HOST=mongodb.example.com
DB_PORT=27017
DB_USER=appuser
DB_USER_PWD=SecurePassword123!
```

Run the container with the environment file:

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  --env-file .env \
  realworld-api
```

---

## 🔐 Secret Management (Production)

**⚠️ Important:** Do not store secrets in plain text environment files in production.

### AWS ECS (Recommended)

Use [AWS Secrets Manager integration](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/secrets-envvar-secrets-manager.html) to inject secrets at runtime:

```json
{
  "containerDefinitions": [{
    "name": "realworld-api",
    "image": "realworld-api:latest",
    "secrets": [
      {
        "name": "SESSION_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account-id:secret:session-secret"
      },
      {
        "name": "JWT_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account-id:secret:jwt-secret"
      },
      {
        "name": "DB_USER_PWD",
        "valueFrom": "arn:aws:secretsmanager:region:account-id:secret:db-password"
      }
    ]
  }]
}
```

### AWS EKS (Recommended)

Use [AWS Secrets Manager or KMS encryption](https://docs.aws.amazon.com/eks/latest/userguide/security-k8s.html) with Kubernetes secrets:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: realworld-api-secrets
type: Opaque
data:
  session-secret: <base64-encoded-value>
  jwt-secret: <base64-encoded-value>
  db-password: <base64-encoded-value>
```

---

## 🗄️ Database Requirements

### MongoDB Connection

The application requires a MongoDB instance to function. The container will attempt to connect to MongoDB on startup using the provided credentials.

**Connection Details:**
- **Engine:** MongoDB
- **Default Port:** 27017
- **Authentication:** Username/Password
- **Database:** Configured via `DB_NAME` environment variable

**Expected Behavior:**
- If MongoDB is not accessible, the application will log connection errors but may continue running
- Database operations will fail until a valid connection is established
- Connection timeout: 10 seconds
- Socket timeout: 45 seconds

### Running MongoDB Locally (Development)

```bash
# Start MongoDB container
docker run -d \
  --name mongodb \
  -p 27017:27017 \
  -e MONGO_INITDB_ROOT_USERNAME=admin \
  -e MONGO_INITDB_ROOT_PASSWORD=password \
  mongo:latest

# Create application database and user
docker exec -it mongodb mongosh -u admin -p password --authenticationDatabase admin --eval '
  use conduit;
  db.createUser({
    user: "appuser",
    pwd: "apppassword",
    roles: [{role: "readWrite", db: "conduit"}]
  });
'

# Run the application
docker run -d \
  --name realworld-api \
  --link mongodb:mongodb \
  -p 3000:3000 \
  -e DB_HOST=mongodb \
  -e DB_NAME=conduit \
  -e DB_USER=appuser \
  -e DB_USER_PWD=apppassword \
  -e SESSION_SECRET=dev-session-secret \
  -e JWT_SECRET=dev-jwt-secret \
  realworld-api
```

---

## 📊 Logging

The application uses **Winston** logging framework with the following configuration:

- **Console Output:** Logs are sent to stdout/stderr (visible via `docker logs`)
- **Log Levels:** 
  - Development (`APP_ENV=dev`): `debug` level
  - Production (`APP_ENV=production`): `warn` level
- **File Logging:** Optional daily rotating file logs in `/app/logs/` directory

### Viewing Logs

```bash
# View real-time logs
docker logs -f realworld-api

# View last 100 lines
docker logs --tail 100 realworld-api

# View logs with timestamps
docker logs -t realworld-api
```

### Persistent Log Storage (Optional)

To persist log files outside the container:

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  -v /host/path/logs:/app/logs \
  --env-file .env \
  realworld-api
```

---

## 🔍 Health Check

The application exposes a REST API on port 3000. You can verify it's running:

```bash
# Check if the container is running
docker ps | grep realworld-api

# Test API endpoint
curl http://localhost:3000/api/

# View container logs to verify startup
docker logs realworld-api
```

**Expected Startup Logs:**
```
{ message: 'server running on port : 3000', level: 'info' }
server running on port : 3000
```

If MongoDB is not configured, you'll also see connection errors (this is expected):
```
{ message: 'Mongoose connection error', level: 'info' }
{ message: 'connect ECONNREFUSED 127.0.0.1:27017', ... }
```

The application will continue running and retry the database connection automatically.

---

## 🛠️ Troubleshooting

### Container Won't Start

1. **Check logs:**
   ```bash
   docker logs realworld-api
   ```

2. **Verify environment variables:**
   ```bash
   docker inspect realworld-api | grep -A 20 "Env"
   ```

3. **Common issues:**
   - Missing required environment variables (`SESSION_SECRET`, `JWT_SECRET`, `DB_HOST`, etc.)
   - MongoDB connection failure (check `DB_HOST`, `DB_PORT`, credentials)
   - Port 3000 already in use on host

### Database Connection Errors

If you see MongoDB connection errors in the logs:

```
Mongoose connection error
Mongoose default connection error: ...
```

**Solutions:**
- Verify MongoDB is running and accessible
- Check `DB_HOST` points to the correct hostname/IP
- Verify `DB_USER` and `DB_USER_PWD` credentials are correct
- Ensure MongoDB port (default 27017) is accessible
- Check network connectivity between containers (use `--link` or Docker networks)

### Application Crashes

```bash
# View crash logs
docker logs realworld-api

# Restart the container
docker restart realworld-api

# Run in foreground for debugging
docker run --rm -it \
  -p 3000:3000 \
  --env-file .env \
  realworld-api
```

---

## 🏗️ Building the Image

To rebuild the Docker image from source:

```bash
# Build the image
docker build -t realworld-api .

# Build with custom tag
docker build -t realworld-api:v1.0.0 .

# Build with no cache
docker build --no-cache -t realworld-api .
```

---

## 📝 API Documentation

This application implements the [RealWorld API specification](https://github.com/gothinkster/realworld/tree/master/api).

**Base URL:** `http://localhost:3000/api`

**Key Endpoints:**
- `POST /api/users/login` - User authentication
- `POST /api/users` - User registration
- `GET /api/articles` - List articles
- `POST /api/articles` - Create article (authenticated)
- `GET /api/profiles/:username` - Get user profile

For complete API documentation, visit: https://github.com/gothinkster/realworld/tree/master/api

---

## 🔒 Security Notes

1. **Never commit secrets** to version control
2. **Use strong, random values** for `SESSION_SECRET` and `JWT_SECRET`
3. **Rotate secrets regularly** in production environments
4. **Use AWS Secrets Manager** or similar secret management services in production
5. **Enable TLS/SSL** when exposing the API to the internet (use a reverse proxy like nginx or ALB)
6. **Update dependencies** regularly to patch security vulnerabilities

---

## 📦 Container Details

- **User:** Application runs as non-root user `appuser` (UID/GID assigned by system)
- **Working Directory:** `/app`
- **Exposed Ports:** 3000
- **Entry Point:** `node build/server.js`
- **Build Artifacts:** TypeScript compiled to JavaScript in `/app/build/` directory

---

## 🆘 Support

For issues related to:
- **Application code:** See the [RealWorld repository](https://github.com/gothinkster/realworld)
- **Containerization:** Review this documentation and Docker logs
- **AWS deployment:** Consult AWS ECS/EKS documentation

---

**Last Updated:** 2024  
**Dockerfile Version:** 1.0  
**Node.js Version:** 18.20.8  
**Base Image:** Amazon Linux 2023
