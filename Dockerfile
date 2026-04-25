FROM node:24-alpine

WORKDIR /app
ENV NODE_ENV=production
ENV HOST=0.0.0.0
ENV PORT=8787
ENV SCL_DATA_PATH=/data/scl-store.json

COPY package.json ./
COPY backend ./backend
COPY webapp ./webapp

RUN mkdir -p /data

EXPOSE 8787
CMD ["npm", "start"]
