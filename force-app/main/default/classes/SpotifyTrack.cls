public with sharing class SpotifyTrack {
    //THese are the properties used to get the values and assign the values to the variable.
    @AuraEnabled public String spotifyTrackId {get; set;}
    @AuraEnabled public String trackName {get; set;}
    @AuraEnabled public String artistName {get; set;}
    @AuraEnabled public String albumName {get; set;}
    @AuraEnabled public Integer durationMs {get; set;}
    @AuraEnabled public String imageUrl {get; set;}
    @AuraEnabled public String previewUrl {get; set;}
    @AuraEnabled public String spotifyUrl {get; set;}
    @AuraEnabled public String artistId { get; set; }
    @AuraEnabled public String albumId { get; set; }

    @AuraEnabled public Id favouriteId {get; set;}
    
    //This method handles each track separatly and returns a clear pretty JSON format structure to disply and easy accessable in the LWC.
    public static SpotifyTrack fromSpotify(Map<String, Object> item){
        SpotifyTrack track = new SpotifyTrack();
        track.spotifyTrackId = (String) item.get('id');
        track.trackName = (String) item.get('name');
        track.durationMs = (Integer) item.get('duration_ms');
        track.previewUrl = (String) item.get('preview_url');

        Map<String, Object> links = (Map<String, Object>) item.get('external_urls');
        if(links != null){
            track.spotifyUrl = (String) links.get('spotify');
        }

        List<Object> artistNames = new List<Object>();
        List<Object> artists = (List<Object>) item.get('artists');
        if(artists != null ){
            for(Object entry : artists){
                Map<String, Object> artist = (Map<String, Object>) entry;
                artistNames.add( (String) artist.get('name'));
                if(track.artistId == null){
                    track.artistId = (String) artist.get('id');
                }
            }
        }
        track.artistName = String.join(artistNames, ',');

        Map<String, Object> album = (Map<String, Object>) item.get('album');
        if(album != null){
            track.albumName = (String) album.get('name');
            if(track.albumId == null){
                track.albumId = (String) album.get('id');
            }
            List<Object> images = (List<Object>) album.get('images');
            if(images != null){
                Map<String, Object> cover = (Map<String, Object>) images[0];
                track.imageUrl = (String) cover.get('url');
            }
        }
        return track;
    }

}