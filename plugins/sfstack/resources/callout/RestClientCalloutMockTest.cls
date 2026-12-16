@IsTest
private class RestClientCalloutMockTest {
  private class TestClient extends RestClient {
    TestClient() {
      super('Test_NC');
    }
    HttpResponse callGet(String path, Map<String, String> queryParams) {
      return get(path, queryParams);
    }
  }

  private class FixedResponse implements HttpCalloutMock {
    private final Integer statusCode;
    private final String body;
    FixedResponse(Integer statusCode, String body) {
      this.statusCode = statusCode;
      this.body = body;
    }
    public HttpResponse respond(HttpRequest request) {
      HttpResponse response = new HttpResponse();
      response.setStatusCode(statusCode);
      response.setBody(body);
      return response;
    }
  }

  @IsTest
  static void send_returnsResponseOn500ByDefault() {
    Test.setMock(HttpCalloutMock.class, new FixedResponse(500, ''));

    Test.startTest();
    HttpResponse response = new TestClient().callGet('/items', null);
    Test.stopTest();

    Assert.areEqual(500, response.getStatusCode());
  }

  @IsTest
  static void send_throwsOn500WhenAsked() {
    Test.setMock(HttpCalloutMock.class, new FixedResponse(500, 'boom'));
    TestClient client = new TestClient();
    client.throwOnErrorStatus();

    Test.startTest();
    try {
      client.callGet('/items', null);
      Assert.fail('Expected RestClient.CalloutException');
    } catch (RestClient.CalloutException e) {
      Assert.areEqual(500, e.statusCode);
      Assert.areEqual('boom', e.responseBody);
    }
    Test.stopTest();
  }

  @IsTest
  static void send_returnsBodyOn200() {
    Test.setMock(HttpCalloutMock.class, new FixedResponse(200, '{"ok":true}'));

    Test.startTest();
    HttpResponse response = new TestClient().callGet('/items', null);
    Test.stopTest();

    Assert.areEqual('{"ok":true}', response.getBody());
  }
}
