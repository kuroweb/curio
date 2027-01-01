FROM node:26.15.1-trixie-slim

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci \
  && npx playwright install --with-deps --only-shell chromium

CMD ["npm", "run", "test:e2e"]
