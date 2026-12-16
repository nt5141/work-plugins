@IsTest
private class RestClientTest {
  private class TestClient extends RestClient {
    TestClient() {
      super('Test_NC');
    }
    HttpResponse callGet(String path, Map<String, String> queryParams) {
      return get(path, queryParams);
    }
  }

  @IsTest
  static void buildQuery_encodesKeysAndValues() {
    String query = RestClient.buildQuery(new Map<String, String>{
      'q' => 'a&b=c d',
      'name' => 'Zoë'
    });

    Assert.isTrue(query.startsWith('?'), query);
    Assert.isTrue(query.contains('q=a%26b%3Dc+d'), query);
    Assert.isTrue(query.contains('name=Zo%C3%AB'), query);
    Assert.areEqual(1, query.countMatches('&'), query);
  }

  @IsTest
  static void buildQuery_skipsNullsAndHandlesEmpty() {
    Assert.areEqual(
      '',
      RestClient.buildQuery(new Map<String, String>{ 'a' => null })
    );
    Assert.areEqual('', RestClient.buildQuery(null));
    Assert.areEqual('', RestClient.buildQuery(new Map<String, String>()));
  }

  @IsTest
  static void buildRequest_setsEndpointMethodBody() {
    HttpRequest request = new TestClient().buildRequest(
      RestClient.HttpVerb.PATCH,
      '/items/1',
      null,
      '{"x":1}',
      null
    );

    Assert.areEqual('callout:Test_NC/items/1', request.getEndpoint());
    Assert.areEqual('PATCH', request.getMethod());
    Assert.areEqual('{"x":1}', request.getBody());
    Assert.areEqual('application/json', request.getHeader('Content-Type'));
  }

  @IsTest
  static void withTimeout_setsTimeout() {
    TestClient client = new TestClient();
    Assert.areEqual(10000, client.timeoutMs);

    client.withTimeout(5000);

    Assert.areEqual(5000, client.timeoutMs);
  }

  @IsTest
  static void buildRequest_rejectsPathWithoutLeadingSlash() {
    try {
      new TestClient().buildRequest(
        RestClient.HttpVerb.GET,
        'items',
        null,
        null,
        null
      );
      Assert.fail('Expected IllegalArgumentException');
    } catch (IllegalArgumentException e) {
      Assert.isTrue(e.getMessage().contains('items'), e.getMessage());
    }
  }

  @IsTest
  static void withTimeout_rejectsOutOfRange() {
    for (Integer milliseconds : new List<Integer>{ 0, 120001 }) {
      try {
        new TestClient().withTimeout(milliseconds);
        Assert.fail('Expected IllegalArgumentException for ' + milliseconds);
      } catch (IllegalArgumentException e) {
        Assert.isNotNull(e.getMessage());
      }
    }
  }

  @IsTest
  static void redactHeaders_dropsSensitiveCaseInsensitive() {
    Map<String, String> safe = RestClient.redactHeaders(
      new Map<String, String>{
        'AUTHORIZATION' => 'Bearer x',
        'x-api-key' => 'k',
        'Cookie' => 'c',
        'X-Trace' => 't',
        'Accept' => 'application/json'
      },
      new Set<String>{ 'x-trace' }
    );

    Assert.areEqual(new Set<String>{ 'Accept' }, safe.keySet());
  }

  @IsTest
  static void send_returnsResponseOn500ByDefault() {
    new HttpMock().whenGetOn('/items').statusCodeInternalServerError().mock();

    Test.startTest();
    HttpResponse response = new TestClient().callGet('/items', null);
    Test.stopTest();

    Assert.areEqual(500, response.getStatusCode());
  }

  @IsTest
  static void send_throwsOn500WhenAsked() {
    new HttpMock().whenGetOn('/items').statusCodeInternalServerError().mock();
    TestClient client = new TestClient();
    client.throwOnErrorStatus();

    Test.startTest();
    try {
      client.callGet('/items', null);
      Assert.fail('Expected RestClient.CalloutException');
    } catch (RestClient.CalloutException e) {
      Assert.areEqual(500, e.statusCode);
    }
    Test.stopTest();
  }

  @IsTest
  static void send_returnsBodyOn200() {
    new HttpMock()
      .whenGetOn('/items')
      .body('{"ok":true}')
      .statusCodeOk()
      .mock();

    Test.startTest();
    HttpResponse response = new TestClient().callGet('/items', null);
    Test.stopTest();

    Assert.areEqual('{"ok":true}', response.getBody());
  }
}
