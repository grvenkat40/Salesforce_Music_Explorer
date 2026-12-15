public with sharing class SpotifyTokenService {
    private static final String CACHE_KEY = 'local.SpotifyCache1.AccessToken';

    public class SpotifyTokenException extends Exception{}

    private class TokenResponse{
            public String access_token;
            public Integer expires_in;
    }

    //Search for the CACHE access Token in the Salesforce's Platform Cache.
    //Request for the access token from the Apex to Spotify server and store it in the local variable.
    public static String getAccessToken(){
        String cachedToken = (String) Cache.Org.get(CACHE_KEY);
        if(String.isNotBlank(cachedToken)){
            return cachedToken;
        }

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Spotify_Accounts/api/token');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        req.setBody('grant_type=client_credentials');

        Http http = new Http();
        HttpResponse res = http.send(req);
        
        if(res.getStatusCode() != 200){
            throw new SpotifyTokenException(
                'Spotify token request failed (HTTP ' + res.getStatusCode() + ').'
            );
        }

        TokenResponse token;
        try{
            token = (TokenResponse) JSON.deserialize(res.getBody(), TokenResponse.class);
        }catch(System.JSONException e){
            throw new SpotifyTokenException('Spotify returned an unreadable token response');
        }

        if(token == null || String.isBlank(token.access_token) || token.expires_in == null || token.expires_in <= 0){
            throw new SpotifyTokenException('Spotify returned an incomplete token response');
        }


        Integer ttlSeconds = Math.min(token.expires_in, 172800);
        if(ttlSeconds >= 300){
            Cache.Org.put(CACHE_KEY, token.access_token, ttlSeconds, Cache.Visibility.NAMESPACE, true);
        }

        return token.access_token;

    }

    public static void discardRejectedToken(String rejectedToken){
        String cachedToken = (String) Cache.Org.get(CACHE_KEY);
        if(cachedToken != null && cachedToken.equals(rejectedToken)){
            Cache.Org.remove(CACHE_KEY);
        }
    }

}