# syntax=docker/dockerfile:1

FROM node:20-alpine AS base
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
RUN corepack enable
WORKDIR /app

FROM base AS deps
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

FROM base AS builder
ARG NEXT_PUBLIC_USE_LOCAL_MONACO=true
ARG NEXT_PUBLIC_REGISTRY_PUBLIC_URL=""
ARG NEXT_PUBLIC_SUPABASE_API_URL=""
ARG NEXT_PUBLIC_SUPABASE_ANON_API_KEY=""

ENV NEXT_PUBLIC_USE_LOCAL_MONACO=$NEXT_PUBLIC_USE_LOCAL_MONACO
ENV NEXT_PUBLIC_REGISTRY_PUBLIC_URL=$NEXT_PUBLIC_REGISTRY_PUBLIC_URL
ENV NEXT_PUBLIC_SUPABASE_API_URL=$NEXT_PUBLIC_SUPABASE_API_URL
ENV NEXT_PUBLIC_SUPABASE_ANON_API_KEY=$NEXT_PUBLIC_SUPABASE_ANON_API_KEY
ENV NEXT_TELEMETRY_DISABLED=1

COPY --from=deps /app/node_modules ./node_modules
COPY --from=deps /app/public ./public
COPY . .
RUN pnpm build

FROM base AS runner
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000

RUN addgroup --system --gid 1001 nodejs && \
    adduser --system --uid 1001 nextjs

COPY --from=deps /app/node_modules ./node_modules
COPY --from=builder /app/package.json ./package.json
COPY --from=builder /app/next.config.js ./next.config.js
COPY --from=builder /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next ./.next

USER nextjs
EXPOSE 3000

CMD ["pnpm", "serve"]
