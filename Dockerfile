FROM aksw/fuseki-vanilla:6.3.0-1

# FUSEKI_HOME build arg is assumed to match that of the base image!
ARG FUSEKI_HOME=/fuseki

ARG FUSEKI_BUILTIN_PLUGINS=${FUSEKI_HOME}/builtin-plugins
ENV FUSEKI_BUILTIN_PLUGINS=${FUSEKI_BUILTIN_PLUGINS}

ENV FUSEKI_USER_PLUGINS=${FUSEKI_BASE}/plugins

# Install curl for downloading plugins
RUN apt-get update && apt-get install -y --no-install-recommends curl gettext-base make \
    && rm -rf /var/lib/apt/lists/*

# Create plugin directories
RUN mkdir -p ${FUSEKI_BUILTIN_PLUGINS} /usr/local/bin

# Download pre-bundled plugins. Versions come from build.vars via the Makefile;
# curl -f makes any HTTP error fail the build instead of saving an error page as a jar.
ARG EXECTRACKER_VERSION
ARG GRAPHQL4SPARQL_VERSION
ARG JENAX_VERSION
ARG JENA_PROXY_VERSION
ARG JENA_INFLIGHT_VERSION

RUN set -eu; cd ${FUSEKI_BUILTIN_PLUGINS}; \
    curl -fLJO "https://github.com/jenax-plus/jena-exectracker/releases/download/v${EXECTRACKER_VERSION}/jena-exectracker-fuseki-plugin-${EXECTRACKER_VERSION}.jar" && \
    curl -fLJO "https://github.com/jenax-plus/graphql4sparql/releases/download/v${GRAPHQL4SPARQL_VERSION}/graphql4sparql-fuseki-plugin-${GRAPHQL4SPARQL_VERSION}.jar" && \
    curl -fLJO "https://github.com/Scaseco/jenax/releases/download/v${JENAX_VERSION}/jenax-arq-plugins-bundle-${JENAX_VERSION}.jar" && \
    curl -fLJO "https://github.com/Scaseco/jenax/releases/download/v${JENAX_VERSION}/jenax-serviceenhancer-preview-plugin-${JENAX_VERSION}.jar" && \
    curl -fLJO "https://github.com/jenax-plus/jena-proxy/releases/download/v${JENA_PROXY_VERSION}/jena-proxy-fuseki-plugin-${JENA_PROXY_VERSION}.jar" && \
    curl -fLJO "https://github.com/jenax-plus/jena-inf-light/releases/download/v${JENA_INFLIGHT_VERSION}/jena-inf-fuseki-plugin-${JENA_INFLIGHT_VERSION}.jar"

# Copy plugins CLI with executable permission.
# Plugins CLI is thus available at /usr/local/bin/plugins
# `plugins` is a thin wrapper: it chowns the data dir to WANT_UID:WANT_GID and
# drops privileges via the base image's run-as.sh, then execs plugins-mgr.sh.
COPY --chmod=755 plugins plugins-mgr.sh /usr/local/bin/

# Create the init.d directory and install the entrypoint wrapper that runs
# /fuseki/init.d/*.sh (as root, in lexical order) before handing off to the base
# entrypoint. The image ships no default scripts; users mount their own into
# /fuseki/init.d (see example/init.d/).
RUN mkdir -p ${FUSEKI_HOME}/init.d
COPY --chmod=755 plus-entrypoint.sh ${FUSEKI_HOME}/plus-entrypoint.sh

# Inherited from base:
# VOLUME /fuseki/run

# Override the base image's ENTRYPOINT ["/fuseki/entrypoint.sh"] with our wrapper.
# plus-entrypoint.sh runs /fuseki/init.d/*.sh as root, then execs the base
# entrypoint, which chowns /fuseki/run to WANT_UID:WANT_GID and drops privileges
# via run-as.sh before starting the server.
ENTRYPOINT ["/fuseki/plus-entrypoint.sh"]

