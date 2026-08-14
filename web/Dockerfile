FROM node:24-alpine AS build

ENV PNPM_HOME=/pnpm
ENV PATH=$PNPM_HOME:$PATH
RUN corepack enable

WORKDIR /workspace
COPY web ./web
COPY shared ./shared

RUN cd web && pnpm install --frozen-lockfile
RUN cd web && pnpm build
RUN cd web && pnpm --filter @smalltalk/server --prod deploy --legacy /runtime/server

FROM node:24-alpine AS runtime

ENV NODE_ENV=production
ENV HOST=0.0.0.0
ENV PORT=8787
ENV SMALLTALK_CLIENT_DIST=/app/client
ENV SMALLTALK_CONTENT_ROOT=/app/content

WORKDIR /app
COPY --from=build --chown=node:node /runtime/server ./server
COPY --from=build --chown=node:node /workspace/web/apps/client/dist ./client
COPY --from=build --chown=node:node /workspace/shared/content ./content

USER node
EXPOSE 8787
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:8787/api/health').then(r=>{if(!r.ok)process.exit(1)}).catch(()=>process.exit(1))"

CMD ["node", "/app/server/dist/index.js"]
