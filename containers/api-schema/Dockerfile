FROM node:26.15.1-trixie-slim

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

CMD ["npm", "run", "build"]
