FROM postgres:18

# Install required packages
RUN apt-get update && apt-get install -y \
    postgresql \ 
    postgresql-contrib \
    postgresql-server-dev-18 \
    build-essential \
    git \
    && rm -rf /var/lib/apt/lists/*

# Install pgsentinel
RUN git clone https://github.com/pgsentinel/pgsentinel.git /tmp/pgsentinel \
    && cd /tmp/pgsentinel \
    && make && make install \
    && rm -rf /tmp/pgsentinel
