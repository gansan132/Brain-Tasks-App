FROM nginx:alpine

# Remove default Nginx configuration
RUN rm /etc/nginx/conf.d/default.conf

# Copy custom Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy React production build
COPY dist/ /usr/share/nginx/html/

# Expose application port
EXPOSE 3000

CMD ["nginx", "-g", "daemon off;"]
