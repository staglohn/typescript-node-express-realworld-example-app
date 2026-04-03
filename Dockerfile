FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js 18
RUN dnf update -y && \
    dnf install -y nodejs npm shadow-utils && \
    dnf clean all

# Verify Node.js version
RUN node --version && npm --version

# Create appuser
RUN groupadd -r appuser && useradd -r -g appuser appuser

# Create app directory
WORKDIR /app

# Copy package files
COPY --chown=appuser:appuser package*.json ./

# Install dependencies (production only)
RUN npm ci --only=production && \
    npm cache clean --force

# Copy TypeScript configuration and source code
COPY --chown=appuser:appuser tsconfig.json ./
COPY --chown=appuser:appuser src ./src

# Install dev dependencies needed for build
RUN npm install --only=development && \
    npm run build-ts && \
    npm prune --production && \
    npm cache clean --force

# Remove source files after build (keep only compiled JavaScript)
RUN rm -rf src tsconfig.json tslint.json

# Change ownership of build directory
RUN chown -R appuser:appuser /app

# Switch to non-root user
USER appuser

# Expose application port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
    CMD node -e "require('http').get('http://localhost:3000/api', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"

# Start the application
CMD ["node", "build/server.js"]
