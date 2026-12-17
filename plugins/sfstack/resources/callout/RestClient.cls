/**
 * Base class for HTTP callouts through a Named Credential.
 * Extend it once per external API and add one typed method per operation.
 *
 * Adapted from trailheadapps/apex-recipes RestClient (CC0-1.0).
 * Changes: native PATCH, per-parameter query encoding, explicit timeout,
 * no forced trailing slash, optional error-status exception, failure logging.
 */
public virtual with sharing class RestClient {
  public enum HttpVerb {
    GET,
    POST,
    PUT,
    PATCH,
    DEL,
    HEAD
  }

  /**
   * Thrown for a non-2xx response when the client was built with throwOnErrorStatus().
   * Shadows System.CalloutException inside this class.
   */
  public class CalloutException extends Exception {
    public Integer statusCode;
    public String responseBody;
  }

  private static final Integer MAX_TIMEOUT_MS = 120000;
  private static final Set<String> SENSITIVE_HEADERS = new Set<String>{
    'authorization',
    'proxy-authorization',
    'cookie',
    'x-api-key'
  };
  private static final Map<String, String> DEFAULT_HEADERS =
    new Map<String, String>{
      'Content-Type' => 'application/json',
      'Accept' => 'application/json'
    };

  @TestVisible
  protected String namedCredentialName;
  @TestVisible
  protected Integer timeoutMs = 10000;
  @TestVisible
  protected Boolean throwOnError = false;
  /** Extra request header names (any case) that must never be logged. */
  protected Set<String> sensitiveHeaders = new Set<String>();
  /** Response header names (any case) that may be logged. All others are dropped. */
  protected Set<String> responseHeadersToLog = new Set<String>{
    'content-type',
    'retry-after',
    'x-request-id'
  };

  public RestClient(String namedCredentialName) {
    this.namedCredentialName = namedCredentialName;
  }

  @SuppressWarnings('PMD.EmptyStatementBlock')
  protected RestClient() {}

  public RestClient withTimeout(Integer milliseconds) {
    if (
      milliseconds == null ||
      milliseconds < 1 ||
      milliseconds > MAX_TIMEOUT_MS
    ) {
      throw new IllegalArgumentException(
        'Timeout must be between 1 and ' +
          MAX_TIMEOUT_MS +
          ' ms, got ' +
          milliseconds
      );
    }
    this.timeoutMs = milliseconds;
    return this;
  }

  public RestClient throwOnErrorStatus() {
    this.throwOnError = true;
    return this;
  }

  @TestVisible
  @SuppressWarnings('PMD.ExcessiveParameterList')
  protected HttpRequest buildRequest(
    HttpVerb method,
    String path,
    Map<String, String> queryParams,
    String body,
    Map<String, String> headers
  ) {
    if (String.isBlank(path) || !path.startsWith('/')) {
      throw new IllegalArgumentException(
        'Path must start with "/", got: ' + path
      );
    }
    HttpRequest request = new HttpRequest();
    request.setMethod(method == HttpVerb.DEL ? 'DELETE' : method.name());
    request.setEndpoint(
      'callout:' + namedCredentialName + path + buildQuery(queryParams)
    );
    request.setTimeout(timeoutMs);
    Map<String, String> effectiveHeaders = headers ?? DEFAULT_HEADERS;
    for (String key : effectiveHeaders.keySet()) {
      request.setHeader(key, effectiveHeaders.get(key));
    }
    if (String.isNotBlank(body)) {
      request.setBody(body);
    }
    return request;
  }

  @SuppressWarnings('PMD.ExcessiveParameterList')
  protected HttpResponse send(
    HttpVerb method,
    String path,
    Map<String, String> queryParams,
    String body,
    Map<String, String> headers
  ) {
    Map<String, String> effectiveHeaders = headers ?? DEFAULT_HEADERS;
    HttpRequest request = buildRequest(
      method,
      path,
      queryParams,
      body,
      effectiveHeaders
    );
    HttpResponse response;
    try {
      response = new Http().send(request);
    } catch (System.CalloutException error) {
      logFailure(request, effectiveHeaders, null, error);
      throw error;
    }
    Integer statusCode = response.getStatusCode();
    if (statusCode < 200 || statusCode > 299) {
      logFailure(request, effectiveHeaders, response, null);
      if (throwOnError) {
        CalloutException error = new CalloutException(
          request.getMethod() +
            ' ' +
            request.getEndpoint() +
            ' returned ' +
            statusCode
        );
        error.statusCode = statusCode;
        error.responseBody = response.getBody();
        throw error;
      }
    }
    return response;
  }

  protected HttpResponse get(String path, Map<String, String> queryParams) {
    return send(HttpVerb.GET, path, queryParams, null, null);
  }

  protected HttpResponse post(String path, String body) {
    return send(HttpVerb.POST, path, null, body, null);
  }

  protected HttpResponse put(String path, String body) {
    return send(HttpVerb.PUT, path, null, body, null);
  }

  protected HttpResponse patch(String path, String body) {
    return send(HttpVerb.PATCH, path, null, body, null);
  }

  protected HttpResponse del(String path) {
    return send(HttpVerb.DEL, path, null, null, null);
  }

  /**
   * Logs a failed callout. Never saves: the entry point calls Logger.saveLog() once.
   * Override to add context, such as a record Id.
   */
  @SuppressWarnings('PMD.EmptyStatementBlock')
  protected virtual void logFailure(
    HttpRequest request,
    Map<String, String> headers,
    HttpResponse response,
    Exception error
  ) {
    // sfstack:nebula:begin
    String message =
      request.getMethod() +
      ' ' +
      request.getEndpoint() +
      (response == null ? ' failed' : ' returned ' + response.getStatusCode());
    LogEntryEventBuilder entry =
      error == null ? Logger.error(message) : Logger.error(message, error);
    entry.setHttpRequestDetails(
      request,
      new List<String>(redactHeaders(headers, sensitiveHeaders).keySet())
    );
    if (response != null) {
      entry.setHttpResponseDetails(
        redactResponse(response, responseHeadersToLog)
      );
    }
    // sfstack:nebula:end
  }

  @TestVisible
  static String buildQuery(Map<String, String> params) {
    if (params == null || params.isEmpty()) {
      return '';
    }
    List<String> pairs = new List<String>();
    for (String key : params.keySet()) {
      String value = params.get(key);
      if (value != null) {
        pairs.add(
          EncodingUtil.urlEncode(key, 'UTF-8') +
            '=' +
            EncodingUtil.urlEncode(value, 'UTF-8')
        );
      }
    }
    return pairs.isEmpty() ? '' : '?' + String.join(pairs, '&');
  }

  @TestVisible
  static HttpResponse redactResponse(
    HttpResponse response,
    Set<String> allowedHeaders
  ) {
    Set<String> allowed = new Set<String>();
    for (
      String name : allowedHeaders == null ? new Set<String>() : allowedHeaders
    ) {
      allowed.add(name.toLowerCase());
    }
    HttpResponse copy = new HttpResponse();
    copy.setStatusCode(response.getStatusCode());
    if (response.getStatus() != null) {
      copy.setStatus(response.getStatus());
    }
    if (response.getBody() != null) {
      copy.setBody(response.getBody());
    }
    for (String key : response.getHeaderKeys()) {
      if (key != null && allowed.contains(key.toLowerCase())) {
        copy.setHeader(key, response.getHeader(key));
      }
    }
    return copy;
  }

  @TestVisible
  static Map<String, String> redactHeaders(
    Map<String, String> headers,
    Set<String> extraSensitive
  ) {
    Set<String> blocked = new Set<String>(SENSITIVE_HEADERS);
    for (String name : extraSensitive ?? new Set<String>()) {
      blocked.add(name.toLowerCase());
    }
    Map<String, String> safe = new Map<String, String>();
    for (String key : (headers ?? new Map<String, String>()).keySet()) {
      if (!blocked.contains(key.toLowerCase())) {
        safe.put(key, headers.get(key));
      }
    }
    return safe;
  }
}
