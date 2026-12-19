# syntax=docker/dockerfile:1
ARG KEYCLOAK_VERSION=26.4
FROM quay.io/keycloak/keycloak:${KEYCLOAK_VERSION}
COPY realm/ /opt/keycloak/data/import/
COPY docker-entrypoint.sh /opt/keycloak/bin/docker-entrypoint.sh
ENV KC_DB=postgres \
    KC_HTTP_ENABLED=true \
    KC_PROXY_HEADERS=xforwarded \
    KC_HEALTH_ENABLED=true
ENTRYPOINT ["/opt/keycloak/bin/docker-entrypoint.sh"]
CMD ["start", "--import-realm"]
