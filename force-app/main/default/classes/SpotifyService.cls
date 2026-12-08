public with sharing class SpotifyService {

    private static final Integer PAGE_SIZE = 10;
    
    //This Aura method enables pagination in Music Explorer by request Spotify for next Page track cards and display it in the UI.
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
    @AuraEnabled
    public static SpotifyArtist getArtistDetails(String artistId){
        if(String.isBlank(artistId)){
            throw new AuraHandledException('Select an artist to view details.');
        }
        String endPoint = 'callout:Spotify_API/v1/artists/' + EncodingUtil.urlEncode(artistId, 'UTF-8');
        HttpResponse res = sendSpotifyGet(endPoint);
        Map<String, Object> artist = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        return SpotifyArtist.fromSpotityArtist(artist);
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
    @AuraEnabled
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