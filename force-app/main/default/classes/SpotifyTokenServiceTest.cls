@isTest
public with sharing class SpotifyTokenServiceTest {
    private static final String CACHE_KEY = 'local.SpotifyCache1.AccessToken';
    
    private class TokenMock implements HttpCalloutMock{
        private Integer statusCode;
        private String responseBody;
        
        TokenMock(Integer statusCode, String responseBody){
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }
    
        public HttpResponse respond(HttpRequest req){
            Assert.areEqual('POST', req.getMethod());
            Assert.areEqual('callout:Spotify_Accounts/api/token', req.getEndpoint());
            Assert.areEqual('grant_type=client_credentials', req.getBody());

            HttpResponse res = new HttpResponse();
            res.setStatusCode(statusCode);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(responseBody);
            return res;
        }
    }

    @isTest
    static void returnsTokenOnSuccess(){
        Cache.Org.remove(CACHE_KEY);
        Test.setMock(HttpCalloutMock.class, new TokenMock(
            200, '{"access_token":"test-token","token_type":"Bearer","expires_in":3600}'
        ));
        Test.startTest();
        String token = SpotifyTokenService.getAccessToken();
        Test.stopTest();
        Assert.areEqual('test-token', token, 'Return the token from the response.');
    }

    @IsTest
    static void throwsWhenCredentialsAreRejected() {
        Cache.Org.remove(CACHE_KEY);
        Test.setMock(HttpCalloutMock.class, new TokenMock(
            401,
            '{"error":"invalid_client"}'
        ));

        Test.startTest();
        try {
            SpotifyTokenService.getAccessToken();
            Assert.fail('Expected SpotifyTokenException for HTTP 401.');
        } catch (SpotifyTokenService.SpotifyTokenException e) {
            Assert.isTrue(e.getMessage().contains('401'), 'Include the HTTP status.');
        }
        Test.stopTest();
    }

    @IsTest
    static void reusesTokenOnSecondCall() {
        Cache.Org.remove(CACHE_KEY);
        Test.setMock(HttpCalloutMock.class, new TokenMock(
            200, '{"access_token":"first-token","expires_in":3600}'
        ));

        Test.startTest();
        String first = SpotifyTokenService.getAccessToken();

        // A second HTTP request would receive a different token.
        Test.setMock(HttpCalloutMock.class, new TokenMock(
            200, '{"access_token":"second-token","expires_in":3600}'
        ));
        String second = SpotifyTokenService.getAccessToken();
        Test.stopTest();

        Assert.areEqual('first-token', first, 'The first call should fetch the token.');
        Assert.areEqual('first-token', second, 'The second call should reuse it.');
    }

    @IsTest
    static void rejectsMalformedJson() {
        assertInvalidTokenResponse('{broken', 'unreadable');
    }

    @IsTest
    static void rejectsMissingAccessToken() {
        assertInvalidTokenResponse('{"expires_in":3600}', 'incomplete');
    }

    private static void assertInvalidTokenResponse(String body, String expectedMessage) {
        Cache.Org.remove(CACHE_KEY);
        Test.setMock(HttpCalloutMock.class, new TokenMock(200, body));

        try {
            SpotifyTokenService.getAccessToken();
            Assert.fail('Expected SpotifyTokenException for an invalid response.');
        } catch (SpotifyTokenService.SpotifyTokenException e) {
            Assert.isTrue(
                e.getMessage().toLowerCase().contains(expectedMessage),
                'Unexpected error message: ' + e.getMessage()
            );
        }
    }

}