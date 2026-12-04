ARG RUBY_VERSION="3.2"

FROM ruby:${RUBY_VERSION} as ruby
ARG RUBY_VERSION
ENV RUBY_VERSION="${RUBY_VERSION}"
RUN rm -rf $GEM_HOME $BUNDLE_PATH $BUNDLE_BIN $BUNDLE_APP_CONFIG
RUN apt-get update && apt-get install -y cmake openssl libssl-dev git
RUN git config --system --add safe.directory '*'

FROM scratch AS app
ARG PUPPET_VERSION
ENV PUPPET_VERSION="${PUPPET_VERSION}"
COPY --from=ruby / /
WORKDIR /app
ENV LANG="C.UTF-8"
COPY . .
RUN script/bootstrap

CMD ["/app/script/cibuild"]
