@IsTest
private class RestClientHttpMockTest {
  private class TestClient extends RestClient {
    TestClient() {
      super('Test_NC');
    }
    HttpResponse callGet(String path, Map<String, String> queryParams) {
      return get(path, queryParams);
    }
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
