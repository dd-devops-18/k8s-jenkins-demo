FROM docker.io/nginxinc/nginx-unprivileged:alpine
ARG BUILD_TAG=local
USER 0
COPY index.html /usr/share/nginx/html/index.html
RUN sed -i "s|__BUILD_TAG__|${BUILD_TAG}|g" /usr/share/nginx/html/index.html \
    && chown 101:101 /usr/share/nginx/html/index.html \
    && chmod 0644 /usr/share/nginx/html/index.html
USER 101
EXPOSE 8080
