# syntax=docker/dockerfile:1

# Multi-stage image: Next.js standalone server + Prisma migrate CLI only.
# Steady-state RAM is much lower than `next start` with a full node_modules tree.

FROM node:20-bookworm-slim AS base
WORKDIR /app
RUN apt-get update \
  && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*

FROM base AS deps
COPY package.json package-lock.json .npmrc ./
RUN npm ci

FROM base AS builder
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# Prisma generate needs a URL during build; runtime uses the real DATABASE_URL.
ENV DATABASE_URL="postgresql://build:build@127.0.0.1:5432/build"
ENV RAILWAY_ENVIRONMENT="build"
ENV NEXT_TELEMETRY_DISABLED=1
ENV NODE_ENV=production
RUN npm run build

FROM base AS runner
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
ENV HOSTNAME=0.0.0.0
# Soft V8 heap cap for small Railway plans (does not raise baseline RSS).
ENV NODE_OPTIONS="--max-old-space-size=384"

RUN groupadd --system --gid 1001 nodejs \
  && useradd --system --uid 1001 --gid nodejs nextjs

COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nodejs /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/prisma ./prisma
COPY --from=builder --chown=nextjs:nodejs /app/scripts/ensure-database-url.mjs ./scripts/ensure-database-url.mjs
COPY --from=builder --chown=nextjs:nodejs /app/scripts/start-production.sh ./scripts/start-production.sh
COPY --from=builder /app/package.json /tmp/app-package.json

# Prisma migrate CLI (+ transitive deps). Process exits before `exec node server.js`.
USER root
RUN PRISMA_VERSION="$(node -p "require('/tmp/app-package.json').dependencies.prisma.replace(/^\^/,'')")" \
  && npm install "prisma@${PRISMA_VERSION}" --omit=dev --no-save \
  && chown -R nextjs:nodejs /app/node_modules \
  && rm -f /tmp/app-package.json
USER nextjs

EXPOSE 3000
CMD ["sh", "./scripts/start-production.sh"]
