# syntax=docker/dockerfile:1.27

# uwsgi needs to compile stuff, but we don't want a compiler in the final image
# so build all deps as wheels in a separate step
FROM docker.io/library/python:3.15-alpine AS wheel-builder

WORKDIR /app
COPY requirements.txt /app/
RUN apk add build-base linux-headers \
 && pip wheel -w wheel -r requirements.txt


# the django runtime target
FROM docker.io/library/python:3.15-alpine AS runtime

WORKDIR /app
# install deps from the wheel-builder step
RUN --mount=type=bind,from=wheel-builder,source=/app/wheel,dst=/app/wheel \
    pip install --no-cache-dir /app/wheel/* \
 && adduser -DH django \
 && apk add --no-cache curl

COPY --parents manage.py forumownik config /app/
COPY docker/uwsgi.ini /etc/uwsgi.ini

USER django:django
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/uwsgi", "--ini", "/etc/uwsgi.ini"]


# the step that builds static site files
FROM runtime AS static-builder
USER 0:0
RUN ./manage.py collectstatic


# the static file server target
FROM docker.io/nginx/nginx-unprivileged:alpine AS nginx

COPY --from=static-builder /app/static /app/static
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 8080
