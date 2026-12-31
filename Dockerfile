# syntax=docker/dockerfile:1
# check=error=true

# This Dockerfile is designed for production, not development. Use with Kamal or build'n'run by hand:
# docker build -t smart_inventory_system .
# docker run -d -p 80:80 -e RAILS_MASTER_KEY=<value from config/master.key> --name smart_inventory_system smart_inventory_system

# For a containerized dev environment, see Dev Containers: https://guides.rubyonrails.org/getting_started_with_devcontainer.html

# Default follows the security-reviewed .ruby-version; pilot Compose also requires an explicit patch version.
ARG RUBY_VERSION=3.4.13
# Update the runtime version and official multi-platform digest together.
FROM docker.io/library/ruby:$RUBY_VERSION-slim-trixie@sha256:99bc83f8c9df265e93b92afda71c3a01af9e826b51208383c48619c1e57ef109 AS base
ARG RUBY_VERSION
LABEL org.opencontainers.image.base.name="docker.io/library/ruby:${RUBY_VERSION}-slim-trixie@sha256:99bc83f8c9df265e93b92afda71c3a01af9e826b51208383c48619c1e57ef109"

# Rails app lives here
WORKDIR /rails

# Install base packages
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 libpq5 && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Set production environment
ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development:test" \
    NOKOGIRI_USE_SYSTEM_LIBRARIES="true" \
    LD_LIBRARY_PATH="/opt/suite-xml/lib"

# Official, checksum-pinned native security updates; no distribution mixing.
FROM base AS native_xml
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential pkg-config xz-utils zlib1g-dev && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives
ADD --checksum=sha256:98087fd181d9070724f3fbc65c7377db03038eb92bd882374daff44940138821 https://download.gnome.org/sources/libxml2/2.15/libxml2-2.15.4.tar.xz /tmp/libxml2.tar.xz
ADD --checksum=sha256:9acfe68419c4d06a45c550321b3212762d92f41465062ca4ea19e632ee5d216e https://download.gnome.org/sources/libxslt/1.1/libxslt-1.1.45.tar.xz /tmp/libxslt.tar.xz
RUN cd /tmp && tar -xf libxml2.tar.xz && cd libxml2-2.15.4 && \
    ./configure --prefix=/opt/suite-xml --without-python --with-zlib --disable-static && \
    make -j2 && make install && \
    cd /tmp && tar -xf libxslt.tar.xz && cd libxslt-1.1.45 && \
    PKG_CONFIG_PATH=/opt/suite-xml/lib/pkgconfig ./configure --prefix=/opt/suite-xml --without-python --disable-static && \
    make -j2 && make install

# Throw-away build stage to reduce size of final image
FROM base AS build
COPY --from=native_xml /opt/suite-xml /opt/suite-xml
ENV PKG_CONFIG_PATH="/opt/suite-xml/lib/pkgconfig" \
    BUNDLE_BUILD__NOKOGIRI="--use-system-libraries"

# Install packages needed to build gems
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libyaml-dev pkg-config zlib1g-dev && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Install application gems
COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    rm -rf "${BUNDLE_PATH}"/ruby/*/gems/nokogiri-*/ports/archives && \
    bundle exec bootsnap precompile --gemfile

# Copy application code
COPY . .

# Precompile bootsnap code for faster boot times
RUN bundle exec bootsnap precompile app/ lib/

# Precompiling assets for production without requiring secret RAILS_MASTER_KEY
RUN SECRET_KEY_BASE_DUMMY=1 ./bin/rails assets:precompile && \
    rm -f tmp/local_secret.txt




# Final stage for app image
FROM base
COPY --from=native_xml /opt/suite-xml /opt/suite-xml
COPY --from=native_xml /tmp/libxml2-2.15.4/Copyright /opt/suite-xml/licenses/libxml2-Copyright
COPY --from=native_xml /tmp/libxslt-1.1.45/Copyright /opt/suite-xml/licenses/libxslt-Copyright
COPY deploy/pilot/native-libraries.json /opt/suite-xml/provenance.json

# Copy built artifacts: gems, application
COPY --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --from=build /rails /rails

# Run and own only the runtime files as a non-root user for security
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash && \
    chown -R rails:rails db log storage tmp && \
    rm -rf /opt/suite-xml/bin /opt/suite-xml/share /opt/suite-xml/include /opt/suite-xml/lib/pkgconfig && \
    rm -f /opt/suite-xml/lib/*.la
USER 1000:1000

# Entrypoint prepares the database.
ENTRYPOINT ["/rails/bin/docker-entrypoint"]

# Start server via Thruster by default, this can be overwritten at runtime
EXPOSE 80
CMD ["./bin/thrust", "./bin/rails", "server"]
