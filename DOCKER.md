# Docker Deployment Guide

## RealWorld API - TypeScript Node.js Express Application

This document provides instructions for building and running the containerized RealWorld API application.

---

## 📋 Prerequisites

- Docker installed on your system
- MongoDB instance accessible from the container
- Required environment variables configured

---

## 🏗️ Building the Docker Image

Build the Docker image using the following command:

```bash
docker build -t realworld-api .
```

**Build Details:**
- Base Image: `public.ecr.aws/amazonlinux/amazonlinux:2023`
- Node.js Version: 18.x (Amazon Linux default)
- Build Time: ~1-2 minutes
- Final Image Size: ~400MB

ℹ️ **Note:** Detailed build logs are available in the **Artifacts** section for troubleshooting.

---

## 🚀 Running the Container

### Basic Run Command

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  -e APP_ENV=production \
  -e APP_PORT=3000 \
  -e SESSION_SECRET=your-session-secret-here \
  -e JWT_SECRET=your-jwt-secret-here \
  -e DB_NAME=conduit \
  -e DB_HOST=your-mongodb-host \
  -e DB_PORT=27017 \
  -e DB_USER=your-db-username \
  -e DB_USER_PWD=your-db-password \
  realworld-api
```

### Using Environment File

Create a `.env` file with your configuration:

```env
APP_ENV=production
APP_PORT=3000
SESSION_SECRET=your-session-secret-here
JWT_SECRET=your-jwt-secret-here
DB_NAME=conduit
DB_HOST=mongodb.example.com
DB_PORT=27017
DB_USER=conduit_user
DB_USER_PWD=secure-password-here
```

Then run:

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  --env-file .env \
  realworld-api
```

---

## 🔐 Environment Variables

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `SESSION_SECRET` | Secret key for Express session encryption | `random-secure-string-32-chars` |
| `JWT_SECRET` | Secret key for JWT token signing | `another-random-secure-string` |
| `DB_NAME` | MongoDB database name | `conduit` |
| `DB_HOST` | MongoDB server hostname or IP | `mongodb.example.com` or `10.0.1.50` |
| `DB_USER` | MongoDB authentication username | `conduit_user` |
| `DB_USER_PWD` | MongoDB authentication password | `secure-password` |

### Optional Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `APP_ENV` | Application environment | `dev` |
| `APP_PORT` | Server port | `3000` |
| `DB_PORT` | MongoDB port | `27017` |

---

## 🔒 Secret Management

**⚠️ IMPORTANT:** Never hardcode secrets in your Dockerfile or commit them to version control.

### Recommended Approaches:

#### For AWS ECS:
Use [AWS Secrets Manager integration](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/secrets-envvar-secrets-manager.html):

```json
{
  "containerDefinitions": [{
    "secrets": [
      {
        "name": "SESSION_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account:secret:session-secret"
      },
      {
        "name": "JWT_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account:secret:jwt-secret"
      },
      {
        "name": "DB_USER_PWD",
        "valueFrom": "arn:aws:secretsmanager:region:account:secret:db-password"
      }
    ]
  }]
}
```

#### For AWS EKS:
Use [AWS Secrets Manager or KMS encryption](https://docs.aws.amazon.com/eks/latest/userguide/security-k8s.html):

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: realworld-secrets
type: Opaque
data:
  session-secret: <base64-encoded-value>
  jwt-secret: <base64-encoded-value>
  db-password: <base64-encoded-value>
```

---

## 🗄️ Database Configuration

### MongoDB Connection

The application connects to MongoDB using the following connection string format:

```
mongodb://[DB_USER]:[DB_USER_PWD]@[DB_HOST]:[DB_PORT]/[DB_NAME]
```

### Database Requirements:

- **MongoDB Version:** 3.6 or higher recommended
- **Authentication:** Username/password authentication required
- **Network Access:** Container must have network connectivity to MongoDB host
- **Database Name:** Default is `conduit` (configurable via `DB_NAME`)

### ⚠️ Important Notes:

1. **Application Startup:** The application will fail to start if MongoDB is not accessible
2. **Connection Timeout:** 10 seconds for initial connection
3. **Socket Timeout:** 45 seconds for inactive connections
4. **Connection Pool:** Up to 10 concurrent connections

### Testing MongoDB Connectivity:

Before running the container, verify MongoDB is accessible:

```bash
# From the Docker host
nc -zv your-mongodb-host 27017

# Or using mongo client
mongo mongodb://your-mongodb-host:27017/conduit -u your-user -p
```

---

## 📊 Health Checks

The application exposes the following endpoints:

- **API Base:** `http://localhost:3000/api`
- **Health Check:** The application doesn't have a dedicated health endpoint, but you can check:
  ```bash
  curl http://localhost:3000/api/tags
  ```

---

## 🔍 Viewing Logs

View container logs:

```bash
# Follow logs in real-time
docker logs -f realworld-api

# View last 100 lines
docker logs --tail 100 realworld-api

# View logs with timestamps
docker logs -t realworld-api
```

**Log Output:** All logs are sent to stdout/stderr for container compatibility.

---

## 🛑 Stopping and Removing

```bash
# Stop the container
docker stop realworld-api

# Remove the container
docker rm realworld-api

# Remove the image
docker rmi realworld-api
```

---

## 🐛 Troubleshooting

### Container Exits Immediately

**Check logs:**
```bash
docker logs realworld-api
```

**Common causes:**
- MongoDB connection failure (check `DB_HOST`, `DB_PORT`, credentials)
- Missing required environment variables
- Port 3000 already in use on host

### MongoDB Connection Errors

**Error:** `Mongoose connection error`

**Solutions:**
1. Verify MongoDB is running and accessible
2. Check network connectivity between container and MongoDB
3. Verify credentials (`DB_USER`, `DB_USER_PWD`)
4. Ensure database exists or user has permission to create it
5. Check firewall rules allow connection to MongoDB port

### Port Already in Use

**Error:** `bind: address already in use`

**Solution:** Use a different host port:
```bash
docker run -p 8080:3000 ...
```

---

## 🔧 Advanced Configuration

### Running with Docker Compose

Create a `docker-compose.yml`:

```yaml
version: '3.8'

services:
  api:
    image: realworld-api
    ports:
      - "3000:3000"
    environment:
      APP_ENV: production
      APP_PORT: 3000
      SESSION_SECRET: ${SESSION_SECRET}
      JWT_SECRET: ${JWT_SECRET}
      DB_NAME: conduit
      DB_HOST: mongodb
      DB_PORT: 27017
      DB_USER: ${DB_USER}
      DB_USER_PWD: ${DB_USER_PWD}
    depends_on:
      - mongodb
    restart: unless-stopped

  mongodb:
    image: mongo:7
    environment:
      MONGO_INITDB_ROOT_USERNAME: ${DB_USER}
      MONGO_INITDB_ROOT_PASSWORD: ${DB_USER_PWD}
      MONGO_INITDB_DATABASE: conduit
    volumes:
      - mongodb_data:/data/db
    restart: unless-stopped

volumes:
  mongodb_data:
```

Run with:
```bash
docker-compose up -d
```

---

## 📝 API Documentation

The application implements the [RealWorld API specification](https://github.com/gothinkster/realworld/tree/master/api).

**Available endpoints:**
- `POST /api/users/login` - User login
- `POST /api/users` - User registration
- `GET /api/user` - Get current user
- `GET /api/profiles/:username` - Get user profile
- `GET /api/articles` - List articles
- `POST /api/articles` - Create article
- `GET /api/tags` - Get tags

---

## 🏷️ Image Information

- **Image Name:** `realworld-api`
- **Exposed Port:** `3000`
- **User:** `appuser` (non-root)
- **Working Directory:** `/app`
- **Entry Point:** `npm run serve`

---

## 📚 Additional Resources

- [RealWorld Specification](https://github.com/gothinkster/realworld)
- [Express.js Documentation](https://expressjs.com/)
- [Mongoose Documentation](https://mongoosejs.com/)
- [Docker Documentation](https://docs.docker.com/)
- [AWS ECS Secrets Management](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/secrets-envvar-secrets-manager.html)
- [AWS EKS Security Best Practices](https://docs.aws.amazon.com/eks/latest/userguide/security-k8s.html)

---

## 📞 Support

For issues related to:
- **Application code:** See the [repository README](readme.md)
- **Docker containerization:** Review this document and check container logs
- **RealWorld specification:** Visit [RealWorld GitHub](https://github.com/gothinkster/realworld)
