module Gemini
  class Response
    attr_reader :status, :meta, :body

    STATUS_INPUT            = 10
    STATUS_SENSITIVE_INPUT  = 11
    STATUS_SUCCESS          = 20
    STATUS_REDIRECT         = 30
    STATUS_REDIRECT_PERM    = 31
    STATUS_TEMP_FAILURE     = 40
    STATUS_SERVER_UNAVAIL   = 41
    STATUS_CGI_ERROR        = 42
    STATUS_PROXY_ERROR      = 43
    STATUS_SLOW_DOWN        = 44
    STATUS_PERM_FAILURE     = 50
    STATUS_NOT_FOUND        = 51
    STATUS_GONE             = 52
    STATUS_PROXY_REFUSED    = 53
    STATUS_BAD_REQUEST      = 59
    STATUS_CLIENT_CERT_REQ  = 60
    STATUS_CERT_NOT_AUTH    = 61
    STATUS_CERT_NOT_VALID   = 62

    def initialize(status, meta, body = "")
      @status = status
      @meta = meta
      @body = body
    end

    def success?
      status >= 20 && status < 30
    end

    def redirect?
      status >= 30 && status < 40
    end

    def input?
      status >= 10 && status < 20
    end

    def failure?
      status >= 40
    end

    def gemini_content?
      success? && meta.start_with?("text/gemini")
    end

    def text_content?
      success? && meta.start_with?("text/")
    end

    def status_description
      case status
      when STATUS_INPUT           then "Input Required"
      when STATUS_SENSITIVE_INPUT then "Sensitive Input Required"
      when STATUS_SUCCESS         then "Success"
      when STATUS_REDIRECT        then "Temporary Redirect"
      when STATUS_REDIRECT_PERM   then "Permanent Redirect"
      when STATUS_TEMP_FAILURE    then "Temporary Failure"
      when STATUS_SERVER_UNAVAIL  then "Server Unavailable"
      when STATUS_CGI_ERROR       then "CGI Error"
      when STATUS_PROXY_ERROR     then "Proxy Error"
      when STATUS_SLOW_DOWN       then "Slow Down"
      when STATUS_PERM_FAILURE    then "Permanent Failure"
      when STATUS_NOT_FOUND       then "Not Found"
      when STATUS_GONE            then "Gone"
      when STATUS_PROXY_REFUSED   then "Proxy Request Refused"
      when STATUS_BAD_REQUEST     then "Bad Request"
      when STATUS_CLIENT_CERT_REQ then "Client Certificate Required"
      when STATUS_CERT_NOT_AUTH   then "Certificate Not Authorized"
      when STATUS_CERT_NOT_VALID  then "Certificate Not Valid"
      else "Unknown Status #{status}"
      end
    end
  end
end
