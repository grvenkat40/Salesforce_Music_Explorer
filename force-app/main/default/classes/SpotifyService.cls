public with sharing class SpotifyService {

    private static final Integer PAGE_SIZE = 10;
    
    //This Aura method enables pagination in Music Explorer by requesting Spotify for next Page track cards and display it in the UI.
    //1
    @AuraEnabled
    public static SpotifyTrackPage searchTracks(String searchText, Integer pageNumber){
        if(String.isBlank(searchText)){
            throw new AuraHandledException('Enter a song name to search...');
        }
        if(pageNumber == null || pageNumber < 1 || pageNumber > 101){
            throw new  AuraHandledException('Choose a page Number between 1 and 101.');
        }
        
        Integer pageOffset = (pageNumber - 1) * PAGE_SIZE;
        String endPoint = 'callout:Spotify_API/v1/search'
            + '?q=' + EncodingUtil.urlEncode(searchText.trim(), 'UTF-8')
            + '&type=track&market=IN'
            + '&limit=' + PAGE_SIZE
            + '&offset=' + pageOffset;

        //Here we send the request to the spotify to fetch the track response based on the use search.
        HttpResponse response = sendSpotifyGet(endPoint);

        //Deserialize the responses
        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
        Map<String, Object> tracks = (Map<String, Object>) body.get('tracks');
        List<Object> items = (List<Object>) tracks.get('items');

        SpotifyTrackPage result = new SpotifyTrackPage();
        result.cards = new List<SpotifyTrack>();
        result.hasNext = tracks.get('next') != null && pageOffset < 1000;
        
        for(Object item : items){
            result.cards.add(SpotifyTrack.fromSpotify((Map<String, Object>) item));
        }
        return result; 
    }

    //2 - It Provide list of artists when user search for type = artists;
    @AuraEnabled
    public static SpotifyArtistPage searchArtist(String artistText, Integer pageNumber){
        if(String.isBlank(artistText)){
            throw new AuraHandledException('Enter a artist name properly');
        }
        if(pageNumber < 1 || pageNumber == null || pageNumber > 101){
            throw new AuraHandledException('Page exceeded search between 1 to 101');
        }
        Integer pageOffSet = (pageNumber - 1) * PAGE_SIZE;
        String apiEndPoint = 'callout:Spotify_API/v1/search'
            + '?q=' + EncodingUtil.urlEncode(artistText, 'UTF-8')
            + '&type=artist&market=IN'
            + '&limit=' + PAGE_SIZE
            + '&offset=' + pageOffSet;
        HttpResponse res = sendSpotifyGet(apiEndPoint);

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        Map<String, Object> artistsPage = (Map<String, Object>) body.get('artists');
        List<Object> items = (List<Object>) artistsPage.get('items');

        SpotifyArtistPage result = new SpotifyArtistPage();
        result.artists = new List<SpotifyArtist>();
        result.hasNext = artistsPage.get('next') != null && pageOffSet < 1000;
        for(Object item : items){
            Map<String, Object> artists = (Map<String, Object>) item;
            result.artists.add(SpotifyArtist.fromSpotityArtist(artists));
        }
        return result;
    }

    //3 - Get details of an Artists using artist ID
    @AuraEnabled(cacheable=true)
    public static SpotifyArtist getArtistDetails(String artistId){
        if(String.isBlank(artistId)){
            throw new AuraHandledException('Select an artist to view details.');
        }
        String endPoint = 'callout:Spotify_API/v1/artists/' + EncodingUtil.urlEncode(artistId, 'UTF-8');
        HttpResponse res = sendSpotifyGet(endPoint);
        Map<String, Object> artist = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        return SpotifyArtist.fromSpotityArtist(artist);
    }

    //this function will retrieve album details for a specific aritst.
    @AuraEnabled(cacheable=true)
    public static SpotifyAlbumPage getArtistsAlbumList(String artistId){
        if(String.isEmpty(artistId)){
            throw new AuraHandledException('Select artist to view albums list');
        }
        String endPoint = 'callout:Spotify_API/v1/artists/' + EncodingUtil.urlEncode(artistId, 'UTF-8') + '/albums?market=IN&limit=10';
        HttpResponse res = sendSpotifyGet(endPoint);
        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        List<Object> items = (List<Object>) body.get('items');
        
        SpotifyAlbumPage results = new SpotifyAlbumPage();
        results.albums = new List<SpotifyAlbum>(); 
        results.hasNext = body.get('next') != null;
        if(items != null){
            for(Object item : items){
                Map<String, Object> album = (Map<String, Object>) item;
                results.albums.add(SpotifyAlbum.formSpotifyAlbum(album));
            }
        }
        return results;
    }

    //4 - Provide list of albums when user search for type = albums
    @AuraEnabled
    public static SpotifyAlbumPage searchAlbum(String albumText, Integer pageNumber){
        if(String.isBlank(albumText)){
            throw new AuraHandledException('Enter a artist name properly');
        }
        if(pageNumber < 1 || pageNumber == null || pageNumber > 101){
            throw new AuraHandledException('Page exceeded search between 1 to 101');
        }
        Integer pageOffSet = (pageNumber - 1) * PAGE_SIZE;
        String apiEndPoint = 'callout:Spotify_API/v1/search'
            + '?q=' + EncodingUtil.urlEncode(albumText, 'UTF-8')
            + '&type=album&market=IN'
            + '&limit=' + PAGE_SIZE
            + '&offset=' + pageOffSet;
        HttpResponse res = sendSpotifyGet(apiEndPoint);

        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        Map<String, Object> albumPage = (Map<String, Object>) body.get('albums');
        List<Object> items = (List<Object>) albumPage.get('items');

        SpotifyAlbumPage result = new SpotifyAlbumPage();
        result.albums = new List<SpotifyAlbum>();
        result.hasNext = albumPage.get('next') != null && pageOffSet < 1000;
        for(Object item : items){
            Map<String, Object> album = (Map<String, Object>) item;
            result.albums.add(SpotifyAlbum.formSpotifyAlbum(album));
        }
        return result;
    }

    //5 - Get the details of album using the album ID
    @AuraEnabled(cacheable=true)
    public static SpotifyAlbum getAlbumDetails(String albumId, Integer trackOffset){
        if(String.isBlank(albumId)){
            throw new AuraHandledException('Select an album to view details.');
        }
        if (trackOffset != null && trackOffset < 0) {
            throw new AuraHandledException('Invalid track position.');
        }
        //Here we are calling album end point by using album ID
        String albumPath = 'callout:Spotify_API/v1/albums/' + EncodingUtil.urlEncode(albumId.trim(), 'UTF-8');
        HttpResponse res = sendSpotifyGet(albumPath + '?market=IN');
        Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        
        //Providing response body to the SpotifyAlbum class to get the clean response
        SpotifyAlbum album = SpotifyAlbum.formSpotifyAlbum(body);
        Map<String, Object> trackPage = (Map<String, Object>) body.get('tracks');
        if(trackOffset != null && trackOffset > 0){
            HttpResponse moreTracks = sendSpotifyGet(albumPath + '/tracks?market=IN&limit10&offset=' + trackOffset);
            trackPage = (Map<String, Object>) JSON.deserializeUntyped(moreTracks.getBody());
        }
        //Retriving track from the album tracks response to display it
        List<Object> items = (List<Object>) trackPage.get('items');
        album.tracks = new List<SpotifyTrack>();
        for(Object item : items){
            //Sending each track item to the SpotifyTrack class to get the clean response for LWC UI.
            SpotifyTrack track = SpotifyTrack.fromSpotify((Map<String, Object>) item);
            track.albumName = album.albumName;
            track.imageUrl = album.imageUrl;
            album.tracks.add(track);
        }
        if (trackPage.get('next') != null && !items.isEmpty()) {
            album.nextTrackOffset = (Integer) trackPage.get('offset') + items.size();
        }
        
        return album;
    }

    //6 - Save Favourite Tracks by User ID in the User favourites and Favourite Track Objects
    @AuraEnabled
    public static string saveFavouriteTrack(SpotifyTrack track){
        if(track == null || String.isBlank(track.spotifyTrackId)){
            throw new AuraHandledException('First select a track to save in favourite.');
        }
        String spotifyTrackId = track.spotifyTrackId.trim();
        Id userId = UserInfo.getUserId();
        Id trackRecordId = findOrCreateFavouriteTrack(spotifyTrackId);
        String favouriteKey = String.valueOf(UserId) + ':' + spotifyTrackId;
        User_Favourite__c favourite = new User_Favourite__c(
            User__c = userId,
            Favourite_Track__c = trackRecordId,
            Favourite_Key_c__c = favouriteKey 
        );
        Database.SaveResult result = Database.insert(favourite, false, AccessLevel.USER_MODE);
        if (result.isSuccess()) {
            return result.getId();
        }

        Database.Error error = result.getErrors()[0];
        if(error.getStatusCode() == StatusCode.DUPLICATE_VALUE){
            List<User_Favourite__c> existing = [
                SELECT Id
                FROM User_Favourite__c
                WHERE Favourite_Key_c__c = :favouriteKey
                    AND User__c = :userId
                    AND Favourite_Track__c = :trackRecordId
                WITH USER_MODE 
                LIMIT 1
            ];
            if(!existing.isEmpty()){
                return existing[0].Id;
            }
        }
        throw new AuraHandledException(
            'Could not save this favourite (' + error.getStatusCode() + ').'
        );
    }

    //7 - THis method save the Favourite track by using track ID given by the above method SaveFavouriteTrack();
    @AuraEnabled
    public static string findOrCreateFavouriteTrack(String spotifyId){
        Id existingId = findTrackID(spotifyId);
        if(existingId != null){
            return existingId;
        }
        String endPoint = 'callout:Spotify_API/v1/tracks/' + EncodingUtil.urlEncode(spotifyId.trim(),'UTF-8');
        HttpResponse res = sendSpotifyGet(endPoint);
        Map<String, Object> item = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        SpotifyTrack details = SpotifyTrack.fromSpotify(item);

        if (String.isBlank(details.trackName)) {
            throw new AuraHandledException('Spotify did not return a title for this track.');
        }
        Favourite_Track__c record = new Favourite_Track__c (
            Name = details.trackName.left(80),
            Album__c = details.albumName?.left(225),
            Artist__c = details.artistName?.left(225),
            Spotify_Track_Id__c = spotifyId,
            Spotify_URL__c = details.spotifyUrl,
            Preview_URL__c = details.previewUrl,
            Image_URL__c = details.imageUrl
        );
        Database.SaveResult result = Database.insert(record, false, AccessLevel.USER_MODE);
        if(result.isSuccess()){
            return result.getId();
        }
        Database.Error error = result.getErrors()[0];
        if (error.getStatusCode() == StatusCode.DUPLICATE_VALUE) {
            existingId = findTrackId(spotifyId);
            if (existingId != null) {
                return existingId;
            }
        }

        throw new AuraHandledException(
            'Could not store the track (' + error.getStatusCode() + ').'
        );
    }

    //8 - FInd the Track if any user already save that track in the Object
    private static Id findTrackId(String spotifyId){
        List<Favourite_Track__c> matches = [
            SELECT Id
            FROM Favourite_Track__c
            WHERE Spotify_Track_Id__c = :spotifyId
            WITH USER_MODE
            LIMIT 1
        ];
        return matches.isEmpty() ? null : matches[0].Id;
    }

    //9 - get the Favourite Track lists based on the User Favourite record.
    @AuraEnabled(cacheable =true)
    public static List<SpotifyTrack> getFavourites(){
        Id currUserId = UserInfo.getUserId();
        List<SpotifyTrack> cards = new List<SpotifyTrack>();
        for(User_Favourite__c fav : [
            SELECT Id,Favourite_Track__r.Name,
                Favourite_Track__r.Spotify_Track_Id__c,
                Favourite_Track__r.Artist__c, 
                Favourite_Track__r.Album__c,
                Favourite_Track__r.Image_URL__c, 
                Favourite_Track__r.Preview_URL__c,
                Favourite_Track__r.Spotify_URL__c
            FROM User_Favourite__c
            WHERE User__c = :currUserId
            WITH USER_MODE
            ORDER BY CreatedDate DESC, Id DESC
        ]){
            Favourite_Track__c track = fav.Favourite_Track__r;
            SpotifyTrack card = new SpotifyTrack();
            card.favouriteId = fav.Id;
            card.spotifyTrackId = track.Spotify_Track_Id__c;
            card.trackName = track.Name;
            card.artistName = track.Artist__c;
            card.albumName = track.Album__c;
            card.imageUrl  = track.Image_URL__c;
            card.previewUrl = track.Preview_URL__c;
            card.spotifyUrl = track.Spotify_URL__c;
            cards.add(card);
        }
        return cards;
    }

    //10 - Remove a favourite track from the favourite list using favourite Id and userId
    @AuraEnabled 
    public static Boolean removeFavourite(Id favouriteId){
        if(favouriteId == null){
            throw new AuraHandledException('Select a favourite track to remove');
        } 
        Id currUserId = UserInfo.getUserId();
        List<User_Favourite__c> matches = [
            SELECT Id
            FROM User_Favourite__c
            WHERE Id = :favouriteId
                AND User__c = :currUserId
            WITH USER_MODE
            LIMIT 1                
        ];
        if(matches.isEmpty()){
            return false;
        }
        try{
            delete as user matches;
            return true;
        }catch(DmlException e){
            throw new AuraHandledException('Could not remove this favourite track');
        }
    }

    //This method will be responsible for handling Endpoint and returns response.
    private static HttpResponse sendSpotifyGet(String apiEndPoint){
        HttpRequest request = new HttpRequest();
        request.setEndpoint(apiEndPoint);
        request.setMethod('GET');
        HttpResponse res;
        String token;
        try{
            token = SpotifyTokenService.getAccessToken();
            request.setHeader('Authorization', 'Bearer ' + token);
            res = new Http().send(request);
        }catch(System.CalloutException e){
            throw new AuraHandledException('Could not search Spotify, Please try again.');
        }catch(SpotifyTokenService.SpotifyTokenException e){
            throw new AuraHandledException('Could not sign in to Spotify. Please try again');
        }

        if(res.getStatusCode() == 401){
            SpotifyTokenService.discardRejectedToken(token);
            throw new AuraHandledException('Spotiy rejected the access token. Search again to reconnect');
        }
        if(res.getStatusCode() == 429){
            String waitSeconds = res.getHeader('Retry-After');
            String message = String.isBlank(waitSeconds) ? 'Spotify is not responding. Try again shortly' : 'Spotify is busy now. Try again in' + waitSeconds + 'seconds';
            throw new AuraHandledException(message);
        }
        if(res.getStatusCode() != 200){
            throw new AuraHandledException('Spotify could not complete your request (HTTP)' + res.getStatusCode());
        }
        return res;
    }

}