@isTest
public with sharing class SpotifyFavouriteRemovalTest {

    private class searchMock implements HttpCalloutMock{
        private String expectedTrackId;
        private Map<String, Object> responseBody;
        searchMock(String expectedTrackId, Map<String, Object> responseBody){
            this.expectedTrackId = expectedTrackId;
            this.responseBody = responseBody;
        }
        public HttpResponse respond(HttpRequest req){
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-type', 'application/json');
            if(req.getEndpoint() == 'callout:Spotify_Accounts/api/token'){
                Assert.areEqual('POST', req.getMethod());
                res.setStatusCode(200);
                res.setBody('{"access_token" : "test-token", "expires_in":3600,"token_type":"Bearer"}');
                return res;
            }
            Assert.areEqual('GET', req.getMethod());
            Assert.areEqual('callout:Spotify_API/v1/tracks/'+expectedTrackId, req.getEndpoint().substringBefore('?'));
            // res.setStatusCode(statusCode);
            res.setBody(JSON.serialize(responseBody));
            return res;
        }
    }

    @isTest
    static void removesFavouriteOnceAndKeepsSharedTrack(){
        Favourite_Track__c track = new Favourite_Track__c(
            Name = 'Get Lucky new Track',
            Spotify_Track_Id__c = 'GLSongTrack',
            Artist__c = 'Daft Punk',
            Album__c = 'Random Access Memories'
        );
        insert track;
        Id currUserId = UserInfo.getUserId();
        User_Favourite__c  userFav = new User_Favourite__c(
            User__c = currUserId,
            Favourite_Track__c = track.Id,
            Favourite_Key_c__c = currUserId + ':' + track.Spotify_Track_Id__c
        );
        // if (!User_Favourite__c.Name.getDescribe().isAutoNumber()) {
        //     userFav.Name = 'Test favourite';
        // }
        insert userFav;
        Test.startTest();
        List<SpotifyTrack> cards = SpotifyService.getFavourites();
        Assert.areEqual(1, cards.size(), 'The user should have one favourite.');
        Boolean firstRemove = SpotifyService.removeFavourite(cards[0].favouriteId);
        Boolean secondRemove = SpotifyService.removeFavourite(cards[0].favouriteId);
        Test.stopTest();

        Assert.areEqual(0, [Select COUNT() FROM User_Favourite__c WHERE Id = :userFav.Id], 'THis track should be deleted because of match.');
        Assert.areEqual(1, [SELECT COUNT() FROM Favourite_Track__c WHERE Id =: track.Id], 'The Shared track still be exist');
    }

    @isTest
    static void saveTrackAndListItsToCurrUser(){
        SpotifyTrack track = new SpotifyTrack();
        track.spotifyTrackId = '69kOkLUCkxIZYexIgSG8rq';
        track.trackName = 'Get Lucky';
        track.artistName = 'Daft Punk';
        track.albumName = 'Random Access Memories';
        track.imageUrl = 'https://example.com/get-lucky.jpg';
        track.previewUrl = null;
        track.spotifyUrl = 'https://open.spotify.com/track/' + track.spotifyTrackId;
        
        Map<String, Object> trackBody = new Map<String, Object>{
            'id' => track.spotifyTrackId,
            'name' => track.trackName,
            'duration_ms' => 369626,
            'preview_url' => null,
            'artists' => new List<Object>{
                new Map<String, Object>{
                    'id' => 'artist123',
                    'name' => track.artistName
                }
            },
            'album' => new Map<String, Object>{
                'id' => 'album123',
                'name' => track.albumName,
                'images' => new List<Object>{
                    new Map<String, Object>{ 'url' => track.imageUrl }
                }
            },
            'external_urls' => new Map<String, Object>{
                'spotify' => track.spotifyUrl
            }
        };
 
        Test.setMock(HttpCalloutMock.class, new searchMock(track.spotifyTrackId, trackBody));

        Test.startTest();
        SpotifyService.saveFavouriteTrack(track);
        Test.stopTest();
        List<Favourite_Track__c> savedTracks = [
            SELECT Id, Name, Artist__c, Album__c, Image_URL__c, Preview_URL__c, Spotify_URL__c
            FROM Favourite_Track__c
            WHERE Spotify_Track_Id__c = :track.spotifyTrackId
        ];
        Assert.areEqual(1, savedTracks.size(), 'Expected One Track was saved');
        Favourite_Track__c saved = savedTracks[0];
        Assert.areEqual(track.trackName, saved.Name);
        Assert.areEqual(track.artistName, saved.Artist__c);
        Assert.areEqual(track.albumName, saved.Album__c);
        Assert.areEqual(track.imageUrl, saved.Image_URL__c);
        Assert.areEqual(track.spotifyUrl, saved.Spotify_URL__c);
        Assert.isNull(saved.Preview_URL__c, 'A track can be saved without a preview.');
        Id currUser = UserInfo.getUserId();
        Integer userLinks = [
            SELECT COUNT()
            FROM User_Favourite__c
            WHERE User__c = :currUser
                AND Favourite_Track__c  = :saved.Id
        ];
        Assert.areEqual(1, userLinks, 'Expected one favourite link for this user and track.');
    }
}