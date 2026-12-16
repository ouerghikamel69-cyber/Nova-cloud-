FROM node:22-alpine
ENV NODE_ENV=production
WORKDIR /app
COPY package.json ./
COPY index.js ./
USER node
EXPOSE 8080
CMD ["npm", "start"]
