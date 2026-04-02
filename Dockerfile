# Base image
FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js 20
RUN dnf update -y && \
    dnf install -y nodejs npm shadow-utils && \
    dnf clean all

# Create appuser
RUN groupadd -r appuser && useradd -r -g appuser appuser

# Create app directory
WORKDIR /app

# Copy package files
COPY --chown=appuser:appuser package*.json ./

# Install all dependencies (including dev dependencies for build)
RUN npm ci && \
    npm cache clean --force

# Copy application source
COPY --chown=appuser:appuser . .

# Build TypeScript application
RUN npm run build-ts && \
    npm prune --production && \
    npm cache clean --force

# Switch to non-root user
USER appuser

# Expose application port
EXPOSE 3000

# Start the application
CMD ["npm", "run", "serve"]
