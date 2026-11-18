FROM node:22-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev
COPY server.mjs handler.mjs ./
USER node
EXPOSE 8799
CMD ["node", "server.mjs"]
