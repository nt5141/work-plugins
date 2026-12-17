@IsTest
private class RestClientLoggingTest {
  private class TestClient extends RestClient {
    TestClient() {
      super('Test_NC');
    }
    HttpResponse callGet(String path) {
      return send(
        RestClient.HttpVerb.GET,
        path,
        null,
        null,
        new Map<String, String>{
          'Authorization' => 'Bearer request-secret',
          'Accept' => 'application/json'
        }
      );
    }
  }

  private class UnauthorizedWithCookie implements HttpCalloutMock {
    public HttpResponse respond(HttpRequest request) {
      HttpResponse response = new HttpResponse();
      response.setStatusCode(401);
      response.setHeader('Content-Type', 'application/json');
      response.setHeader('Set-Cookie', 'session=response-secret');
      response.setBody('{"error":"unauthorized"}');
      return response;
    }
  }

  @IsTest
  static void logFailure_keepsSecretHeadersOutOfTheLog() {
    Test.setMock(HttpCalloutMock.class, new UnauthorizedWithCookie());

    Test.startTest();
    new TestClient().callGet('/items');
    Logger.saveLog();
    Test.stopTest();
    Test.getEventBus().deliver();

    List<LogEntry__c> entries = [
      SELECT
        Message__c,
        HttpRequestHeaders__c,
        HttpRequestHeaderKeys__c,
        HttpResponseHeaders__c
      FROM LogEntry__c
      WHERE HttpRequestEndpoint__c != NULL
    ];
    Assert.areEqual(1, entries.size(), 'one log entry for the failed call');
    String logged = JSON.serialize(entries[0]);
    Assert.isTrue(entries[0].Message__c.contains('401'), entries[0].Message__c);
    Assert.isFalse(logged.contains('request-secret'), logged);
    Assert.isFalse(logged.contains('response-secret'), logged);
    Assert.isTrue(
      entries[0].HttpRequestHeaderKeys__c.contains('Accept'),
      logged
    );
    Assert.isTrue(
      entries[0].HttpResponseHeaders__c.contains('Content-Type'),
      logged
    );
  }
}
