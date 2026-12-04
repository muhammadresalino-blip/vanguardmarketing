# ---------- 1. Build frontend ----------
FROM node:24-alpine AS build
WORKDIR /app
RUN corepack enable

# Butuh devDependencies (vite, tailwind) => install penuh, bukan --prod.
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile

COPY index.html vite.config.js ./
COPY public ./public
COPY src ./src
RUN pnpm build

# ---------- 2. Runtime (API + dist) ----------
FROM node:24-alpine AS runtime
WORKDIR /app
RUN corepack enable

ENV NODE_ENV=production
ENV PORT=4000

# Hanya dependency produksi.
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile --prod

# Server butuh src/lib (seed.js, constants.js).
COPY server ./server
COPY src/lib ./src/lib

# Ambil hasil build Vite dari stage sebelumnya.
COPY --from=build /app/dist ./dist

EXPOSE 4000
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s \
  CMD wget -qO- http://localhost:4000/api/health || exit 1

CMD ["node", "server/index.js"]