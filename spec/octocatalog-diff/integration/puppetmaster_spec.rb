# frozen_string_literal: true

require_relative 'integration_helper'

require 'json'

module OctocatalogDiff
  class PuppetMasterIntegration
    class Server
      def initialize(options = {})
        server_opts = options.dup
        server_opts[:rsa_key] ||= File.read(OctocatalogDiff::Spec.fixture_path('ssl/generated/server.key'))
        server_opts[:cert] ||= File.read(OctocatalogDiff::Spec.fixture_path('ssl/generated/server.crt'))
        @test_server = nil
        3.times do
          @test_server = SSLTestServer.new(server_opts)
          @test_server.start
          break if @test_server.port > 0
        end
        raise OctocatalogDiff::Spec::FixtureError, 'Unable to instantiate SSLTestServer' unless @test_server.port > 0
      end

      def stop
        @test_server.stop
      end

      def port
        @test_server.port
      end
    end

    class Util
      def self.respond(code, message, content_type = nil, body = '')
        response = "HTTP/1.1 #{code} #{message}\n"
        response += "Connection: close\n"
        response += "Content-Type: #{content_type}; charset=UTF-8\n" if content_type
        response += "Content-Length: #{body.length}\n"
        response += "\n"
        response += body
        response
      end

      def self.parse_body(body)
        require 'cgi'
        pairs = body.split('&').map { |x| CGI.unescape(x).split('=', 2) }
        pairs.inject({}) { |a, e| a.merge!(e[0] => e[1]) }
      end

      def self.facts_match(body)
        facts = JSON.parse(CGI.unescape(parse_body(body)['facts']))
        facts.delete('_timestamp')
        desired_facts = {
          'name' => 'rspec-node.xyz.github.net',
          'values' => JSON.parse(File.read(OctocatalogDiff::Spec.fixture_path('facts/facts.json')))
        }
        desired_facts['values'].delete('_timestamp')

        return nil if facts == desired_facts

        respond(499, 'Wrong facts', nil, '{"error":"Wrong facts"}')
      end
    end

    class CatalogWithFactsV2 < OctocatalogDiff::PuppetMasterIntegration::Util
      def self.response(method, uri, _headers, body)
        return respond(400, 'Bad Request', nil, '{"error":"Only POST is supported here"}') if method != :post
        return respond(404, 'Not Found', nil, '{"error":"Unexpected URL received"}') if uri != '/production/catalog/my.rspec.node'

        catalog = File.read(OctocatalogDiff::Spec.fixture_path('catalogs/catalog-2.json'))
                      .gsub(/\r\n/n, "\n").gsub(/\n/n, "\r\n")
        facts_match(body) || respond(200, 'OK', 'application/pson', catalog)
      end
    end

    class CatalogWithFactsV3 < OctocatalogDiff::PuppetMasterIntegration::Util
      def self.response(method, uri, _headers, body)
        return respond(400, 'Bad Request', nil, '{"error":"Only POST is supported here"}') if method != :post
        return respond(404, 'Not Found', nil, '{"error":"Unexpected URL received"}') if uri != '/puppet/v3/catalog/my.rspec.node'

        catalog = File.read(OctocatalogDiff::Spec.fixture_path('catalogs/catalog-2-v4.json'))
                      .gsub(/\r\n/n, "\n").gsub(/\n/n, "\r\n")
        facts_match(body) || respond(200, 'OK', 'application/pson', catalog)
      end
    end
  end
end
