require "socket"
require "openssl"
require "uri"
require "timeout"

module Gemini
  class Connection
    DEFAULT_PORT = 1965
    MAX_REDIRECTS = 5
    TIMEOUT = 10
    DNS_TIMEOUT = 5
    TLS_TIMEOUT = 5
    MAX_POOL_SIZE = 2
    POOL_IDLE_TIMEOUT = 60

    class ConnectionError < StandardError; end
    class TooManyRedirects < StandardError; end
    class InvalidResponse < StandardError; end

    def initialize
      @connection_pool = {}
      @pool_mutex = Mutex.new
    end

    def fetch(url, redirect_count: 0)
      raise TooManyRedirects, "Too many redirects" if redirect_count > MAX_REDIRECTS

      uri = parse_uri(url)
      raw = request_with_retry(uri)
      response = parse_response(raw)

      if response.redirect?
        redirect_url = resolve_url(response.meta, uri)
        return fetch(redirect_url, redirect_count: redirect_count + 1)
      end

      response
    end

    def resolve_url(target, base_uri)
      return target if target.match?(%r{^[a-z]+://})

      port = base_uri.port || DEFAULT_PORT
      host_part = port == DEFAULT_PORT ? base_uri.host : "#{base_uri.host}:#{port}"

      if target.start_with?("//")
        "gemini:#{target}"
      elsif target.start_with?("/")
        "gemini://#{host_part}#{target}"
      else
        base_path = base_uri.path.sub(%r{/[^/]*$}, "/")
        "gemini://#{host_part}#{base_path}#{target}"
      end
    end

    private

    def request_with_retry(uri, retry_count: 0)
      request(uri)
    rescue ConnectionError => e
      transient_error = e.message.match?(/timeout|ECONNREFUSED|EHOSTUNREACH/i)
      
      if transient_error && retry_count < 3
        backoff = 2 ** retry_count
        sleep(backoff)
        request_with_retry(uri, retry_count: retry_count + 1)
      else
        raise
      end
    end

    def pool_key(host, port)
      "#{host}:#{port}"
    end

    def get_pooled_connection(host, port)
      key = pool_key(host, port)
      
      @pool_mutex.synchronize do
        while @connection_pool[key]&.any?
          ssl = @connection_pool[key].shift
          return ssl if connection_alive?(ssl)
          ssl.close rescue nil
        end
      end
      
      nil
    end

    def return_connection_to_pool(host, port, ssl)
      key = pool_key(host, port)
      
      @pool_mutex.synchronize do
        @connection_pool[key] ||= []
        if @connection_pool[key].length < MAX_POOL_SIZE
          @connection_pool[key] << ssl
        else
          ssl.close
        end
      end
    rescue => e
      ssl&.close
    end

    def connection_alive?(ssl)
      return false unless ssl
      
      begin
        # Try a non-blocking read with 0 timeout
        # If we get EAGAIN/WaitReadable, the socket is clean and ready
        # If we get data, the connection wasn't fully consumed (don't reuse)
        # If we get EOF/error, the connection is dead
        ssl.read_nonblock(1)
        false  # Got data when we shouldn't have - connection is dirty
      rescue IO::WaitReadable
        true   # No data waiting - connection is clean and ready
      rescue EOFError, OpenSSL::SSL::SSLError, Errno::EBADF
        false  # Connection is dead or closed
      rescue => e
        false  # Any other error means don't reuse
      end
    end

    def create_connection(uri)
      tcp = nil
      ssl = nil
      
      begin
        tcp = Timeout.timeout(DNS_TIMEOUT) { TCPSocket.new(uri.host, uri.port) }
      rescue Timeout::Error
        raise ConnectionError, "DNS lookup timeout for #{uri.host}"
      rescue Errno::ECONNREFUSED => e
        raise ConnectionError, "Connection refused to #{uri.host}:#{uri.port}"
      rescue Errno::EHOSTUNREACH, SocketError => e
        raise ConnectionError, "#{e.class}: #{e.message}"
      end

      ctx = OpenSSL::SSL::SSLContext.new
      ctx.verify_mode = OpenSSL::SSL::VERIFY_NONE
      ctx.min_version = OpenSSL::SSL::TLS1_2_VERSION

      ssl = OpenSSL::SSL::SSLSocket.new(tcp, ctx)
      ssl.hostname = uri.host
      
      begin
        Timeout.timeout(TLS_TIMEOUT) { ssl.connect }
      rescue Timeout::Error
        ssl&.close
        tcp&.close
        raise ConnectionError, "TLS handshake timeout for #{uri.host}"
      rescue OpenSSL::SSL::SSLError => e
        ssl&.close
        tcp&.close
        raise ConnectionError, "TLS error: #{e.message}"
      end
      
      ssl
    end

    def parse_uri(url)
      url = "gemini://#{url}" unless url.match?(%r{^[a-z]+://})
      uri = URI.parse(url)
      uri.port ||= DEFAULT_PORT
      uri
    end

    def request(uri)
      ssl = get_pooled_connection(uri.host, uri.port) || create_connection(uri)
      
      begin
        request_url = "gemini://#{uri.host}"
        request_url += ":#{uri.port}" if uri.port != DEFAULT_PORT
        request_url += uri.path.empty? ? "/" : uri.path
        request_url += "?#{uri.query}" if uri.query

        ssl.write("#{request_url}\r\n")

        response = +""
        loop do
          begin
            chunk = ssl.read_nonblock(16384)
            response << chunk
          rescue IO::WaitReadable
            break unless IO.select([ssl], nil, nil, TIMEOUT)
            retry
          rescue EOFError, OpenSSL::SSL::SSLError
            break
          end
        end

        response
      rescue Errno::ECONNREFUSED, Errno::ETIMEDOUT, Errno::EHOSTUNREACH,
             SocketError, OpenSSL::SSL::SSLError => e
        raise ConnectionError, "#{e.class}: #{e.message}"
      ensure
        if response && !response.empty?
          return_connection_to_pool(uri.host, uri.port, ssl)
        else
          ssl&.close
        end
      end
    end

    def parse_response(raw)
      raise InvalidResponse, "Empty response" if raw.nil? || raw.empty?

      header_end = raw.index("\r\n")
      raise InvalidResponse, "Malformed response header" unless header_end

      header = raw[0...header_end]
      body = raw[(header_end + 2)..]

      match = header.match(/^(\d{2})\s+(.*)$/)
      raise InvalidResponse, "Invalid header: #{header}" unless match

      status = match[1].to_i
      meta = match[2]

      Response.new(status, meta, body || "")
    end
  end
end
