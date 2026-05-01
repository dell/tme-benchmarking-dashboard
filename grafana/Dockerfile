FROM grafana/grafana:12.3.2

USER root
#RUN apt-get update && apt-get install -y gettext-base && rm -rf /var/lib/apt/lists/*
RUN apk add gettext

COPY grafana-entrypoint.sh /grafana-entrypoint.sh
RUN chmod +x /grafana-entrypoint.sh

ENTRYPOINT ["/bin/sh", "/grafana-entrypoint.sh"]
