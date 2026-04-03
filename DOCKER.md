# Docker Deployment Guide

## RealWorld API - TypeScript/Express Application

This document provides instructions for building and running the containerized RealWorld API application.

---

## 📋 Prerequisites

- Docker installed (version 20.10 or later recommended)
- Access to a MongoDB instance (required for application startup)

---

## 🏗️ Building the Docker Image

Build the Docker image from the repository root:

```bash
docker build -t realworld-api:latest .
```

**Build Details:**
- Base Image: `public.ecr.aws/amazonlinux/amazonlinux:2023`
- Node.js Version: 18.20.8
- Build Process: TypeScript compilation → Production dependencies only
- Security: Runs as non-root user `appuser`

---

## 🚀 Running the Container

### Basic Run Command

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  -e DB_HOST=your-mongodb-host \
  -e DB_USER=your-db-user \
  -e DB_USER_PWD=your-db-password \
  -e DB_NAME=conduit \
  -e JWT_SECRET=your-jwt-secret \
  -e SESSION_SECRET=your-session-secret \
  realworld-api:latest
```

### With All Environment Variables

```bash
docker run -d \
  --name realworld-api \
  -p 3000:3000 \
  -e APP_ENV=production \
  -e APP_PORT=3000 \
  -e DB_HOST=mongodb.example.com \
  -e DB_PORT=27017 \
  -e DB_USER=api_user \
  -e DB_USER_PWD=secure_password \
  -e DB_NAME=conduit \
  -e JWT_SECRET=your-strong-jwt-secret-key \
  -e SESSION_SECRET=your-strong-session-secret-key \
  realworld-api:latest
```

---

## 🔐 Environment Variables

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `DB_HOST` | MongoDB server hostname or IP | `mongodb.example.com` |
| `DB_USER` | MongoDB username | `api_user` |
| `DB_USER_PWD` | MongoDB password | `secure_password` |
| `DB_NAME` | MongoDB database name | `conduit` |
| `JWT_SECRET` | Secret key for JWT token signing | `your-strong-jwt-secret` |
| `SESSION_SECRET` | Secret key for Express session encryption | `your-strong-session-secret` |

### Optional Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `APP_ENV` | Application environment (dev/stage/production) | `dev` |
| `APP_PORT` | Server port | `3000` |
| `DB_PORT` | MongoDB port | `27017` |

---

## 🔒 Security Recommendations

### Secret Management

**⚠️ CRITICAL:** Never hardcode secrets in your deployment files or commit them to version control.

For production deployments, use secure secret management:

- **AWS ECS:** Use [AWS Secrets Manager integration](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/secrets-envvar-secrets-manager.html)
  ```json
  {
    "secrets": [
      {
        "name": "JWT_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account:secret:jwt-secret"
      },
      {
        "name": "SESSION_SECRET",
        "valueFrom": "arn:aws:secretsmanager:region:account:secret:session-secret"
      },
      {
        "name": "DB_USER_PWD",
        "valueFrom": "arn:aws:secretsmanager:region:account:secret:db-password"
      }
    ]
  }
  ```

- **AWS EKS:** Use [AWS Secrets Manager or KMS encryption](https://docs.aws.amazon.com/eks/latest/userguide/security-k8s.html)

### Generate Strong Secrets

Generate cryptographically secure secrets:

```bash
# Generate JWT_SECRET
openssl rand -base64 32

# Generate SESSION_SECRET
openssl rand -base64 32
```

---

## 🗄️ Database Requirements

### MongoDB Connection

The application requires a MongoDB instance to start successfully. The connection string is built as:

```
mongodb://{DB_USER}:{DB_USER_PWD}@{DB_HOST}:{DB_PORT}/{DB_NAME}
```

**Connection Settings:**
- Connection timeout: 10 seconds
- Socket timeout: 45 seconds
- Connection pool size: 10

**⚠️ Important:** The application will fail to start if MongoDB is not accessible. Ensure your MongoDB instance is running and network connectivity is configured before starting the container.

### Running MongoDB with Docker (Development Only)

For local development, you can run MongoDB in a container:

```bash
docker run -d \
  --name mongodb \
  -p 27017:27017 \
  -e MONGO_INITDB_ROOT_USERNAME=root \
  -e MONGO_INITDB_ROOT_PASSWORD=secret \
  mongo:latest
```

Then connect your application:

```bash
docker run -d \
  --name realworld-api \
  --link mongodb:mongodb \
  -p 3000:3000 \
  -e DB_HOST=mongodb \
  -e DB_USER=root \
  -e DB_USER_PWD=secret \
  -e DB_NAME=conduit \
  -e JWT_SECRET=$(openssl rand -base64 32) \
  -e SESSION_SECRET=$(openssl rand -base64 32) \
  realworld-api:latest
```

---

## 🏥 Health Check

The container includes a built-in health check that verifies the API is responding:

```bash
# Check container health status
docker inspect --format='{{.State.Health.Status}}' realworld-api

# View health check logs
docker inspect --format='{{range .State.Health.Log}}{{.Output}}{{end}}' realworld-api
```

**Health Check Configuration:**
- Interval: 30 seconds
- Timeout: 3 seconds
- Start period: 40 seconds
- Retries: 3

---

## 📊 Monitoring and Logs

### View Application Logs

```bash
# Follow logs in real-time
docker logs -f realworld-api

# View last 100 lines
docker logs --tail 100 realworld-api

# View logs with timestamps
docker logs -t realworld-api
```

**Log Format:** JSON structured logs (compatible with AWS CloudWatch Logs)

### Container Metrics

```bash
# View resource usage
docker stats realworld-api

# Inspect container details
docker inspect realworld-api
```

---

## 🔧 Troubleshooting

### Application Won't Start

1. **Check MongoDB connectivity:**
   ```bash
   docker logs realworld-api | grep -i mongo
   ```

2. **Verify environment variables:**
   ```bash
   docker exec realworld-api env | grep DB_
   ```

3. **Test MongoDB connection from container:**
   ```bash
   docker exec -it realworld-api sh -c "curl -v telnet://$DB_HOST:$DB_PORT"
   ```

### Common Issues

| Issue | Solution |
|-------|----------|
| "Mongoose connection error" | Verify MongoDB is running and accessible at `DB_HOST:DB_PORT` |
| "Authentication failed" | Check `DB_USER` and `DB_USER_PWD` credentials |
| Port already in use | Change host port: `-p 8080:3000` |
| Container exits immediately | Check logs: `docker logs realworld-api` |

---

## 🌐 API Endpoints

Once running, the API is available at:

- **Base URL:** `http://localhost:3000/api`
- **Health Check:** `http://localhost:3000/api` (returns 200 if healthy)

### Example API Calls

```bash
# Health check
curl http://localhost:3000/api

# Register a user
curl -X POST http://localhost:3000/api/users \
  -H "Content-Type: application/json" \
  -d '{"user":{"username":"test","email":"test@example.com","password":"password123"}}'

# Login
curl -X POST http://localhost:3000/api/users/login \
  -H "Content-Type: application/json" \
  -d '{"user":{"email":"test@example.com","password":"password123"}}'
```

---

## 🚢 Production Deployment

### AWS ECS Task Definition Example

```json
{
  "family": "realworld-api",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "256",
  "memory": "512",
  "containerDefinitions": [
    {
      "name": "realworld-api",
      "image": "your-ecr-repo/realworld-api:latest",
      "portMappings": [
        {
          "containerPort": 3000,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {"name": "APP_ENV", "value": "production"},
        {"name": "DB_HOST", "value": "your-mongodb-host"},
        {"name": "DB_NAME", "value": "conduit"},
        {"name": "DB_USER", "value": "api_user"},
        {"name": "DB_PORT", "value": "27017"}
      ],
      "secrets": [
        {
          "name": "JWT_SECRET",
          "valueFrom": "arn:aws:secretsmanager:region:account:secret:jwt-secret"
        },
        {
          "name": "SESSION_SECRET",
          "valueFrom": "arn:aws:secretsmanager:region:account:secret:session-secret"
        },
        {
          "name": "DB_USER_PWD",
          "valueFrom": "arn:aws:secretsmanager:region:account:secret:db-password"
        }
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/realworld-api",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "ecs"
        }
      },
      "healthCheck": {
        "command": ["CMD-SHELL", "node -e \"require('http').get('http://localhost:3000/api', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})\""],
        "interval": 30,
        "timeout": 5,
        "retries": 3,
        "startPeriod": 40
      }
    }
  ]
}
```

### Kubernetes Deployment Example

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: realworld-api
spec:
  replicas: 2
  selector:
    matchLabels:
      app: realworld-api
  template:
    metadata:
      labels:
        app: realworld-api
    spec:
      containers:
      - name: realworld-api
        image: your-ecr-repo/realworld-api:latest
        ports:
        - containerPort: 3000
        env:
        - name: APP_ENV
          value: "production"
        - name: DB_HOST
          value: "mongodb-service"
        - name: DB_NAME
          value: "conduit"
        - name: DB_USER
          valueFrom:
            secretKeyRef:
              name: mongodb-credentials
              key: username
        - name: DB_USER_PWD
          valueFrom:
            secretKeyRef:
              name: mongodb-credentials
              key: password
        - name: JWT_SECRET
          valueFrom:
            secretKeyRef:
              name: api-secrets
              key: jwt-secret
        - name: SESSION_SECRET
          valueFrom:
            secretKeyRef:
              name: api-secrets
              key: session-secret
        livenessProbe:
          httpGet:
            path: /api
            port: 3000
          initialDelaySeconds: 40
          periodSeconds: 30
        readinessProbe:
          httpGet:
            path: /api
            port: 3000
          initialDelaySeconds: 10
          periodSeconds: 5
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "512Mi"
            cpu: "500m"
---
apiVersion: v1
kind: Service
metadata:
  name: realworld-api
spec:
  selector:
    app: realworld-api
  ports:
  - protocol: TCP
    port: 80
    targetPort: 3000
  type: LoadBalancer
```

---

## 📝 Notes

- **Logging:** All logs are sent to stdout/stderr in JSON format for container-native log aggregation
- **User:** Application runs as non-root user `appuser` (UID/GID assigned by system)
- **Port:** Application listens on port 3000 (configurable via `APP_PORT`)
- **Build Time:** Approximately 1-2 minutes depending on network speed
- **Image Size:** ~400MB (includes Node.js 18 runtime and dependencies)

---

## 🔄 Updating the Application

To deploy a new version:

1. Rebuild the image with a new tag:
   ```bash
   docker build -t realworld-api:v2.0.0 .
   ```

2. Stop and remove the old container:
   ```bash
   docker stop realworld-api
   docker rm realworld-api
   ```

3. Start the new version:
   ```bash
   docker run -d --name realworld-api -p 3000:3000 [env vars] realworld-api:v2.0.0
   ```

---

## 📚 Additional Resources

- [RealWorld API Spec](https://github.com/gothinkster/realworld)
- [Express.js Documentation](https://expressjs.com/)
- [Mongoose Documentation](https://mongoosejs.com/)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [AWS ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
