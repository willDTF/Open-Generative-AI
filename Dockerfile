# Stage 1: Clone repo with all submodules from GitHub
# This ensures submodules are always present regardless of how Portainer clones the repo
FROM alpine/git AS source
ARG REPO_URL=https://github.com/willdtf/Open-Generative-AI.git
RUN git clone --recurse-submodules --depth 1 ${REPO_URL} /source

# Stage 2: Install dependencies
FROM node:20-alpine AS deps
WORKDIR /app
COPY --from=source /source/package*.json ./
COPY --from=source /source/packages/studio/package*.json ./packages/studio/
COPY --from=source /source/packages/Vibe-Workflow/packages/workflow-builder/package*.json \
     ./packages/Vibe-Workflow/packages/workflow-builder/
COPY --from=source /source/packages/Open-Poe-AI/packages/agents/package*.json \
     ./packages/Open-Poe-AI/packages/agents/
COPY --from=source /source/packages/Open-AI-Design-Agent/packages/design-agent/package*.json \
     ./packages/Open-AI-Design-Agent/packages/design-agent/
RUN npm install

# Stage 3: Build packages and Next.js app
FROM node:20-alpine AS builder
WORKDIR /app
COPY --from=source /source .
COPY --from=deps /app/node_modules ./node_modules
RUN npm run build:packages && npm run build

# Stage 4: Minimal production runner
FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/package.json ./package.json
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
    CMD wget -qO- http://localhost:3000/ || exit 1
CMD ["npm", "start"]
