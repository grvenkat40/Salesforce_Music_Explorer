public with sharing class SpotifyAlbum {
    @AuraEnabled public String albumId {get; set;}
    @AuraEnabled public String albumName {get; set;}
    @AuraEnabled public String artistName {get; set;}
    @AuraEnabled public String artistId {get; set;}
    @AuraEnabled public String imageUrl {get; set;}
    @AuraEnabled public String releaseDate {get; set;}
    @AuraEnabled public String spotifyUrl {get; set;}
    @AuraEnabled public Integer totalTracks {get; set;}
    @AuraEnabled public List<SpotifyTrack> tracks {get; set;}
    @AuraEnabled public Integer nextTrackOffset {get; set;}

    public static SpotifyAlbum formSpotifyAlbum(Map<String, Object> item){
        SpotifyAlbum album = new SpotifyAlbum();
        album.albumId = (String) item.get('id');
        album.albumName = (String) item.get('name');
        List<Object> artists = (List<Object>) item.get('artists');
        List<String> names = new List<String>();
        if(artists != null){
            for(Object art : artists){
                Map<String, Object> artist = (Map<String, Object>) art;
                names.add((String) artist.get('name'));
                if(album.artistId == null){
                    album.artistId = (String) artist.get('id');
                }
            }
        }
        album.artistName = String.join(names, ',');
        List<Object> images = (List<Object>) item.get('images');
        Map<String, Object> image = (Map<String, Object>) images[0];
        album.imageUrl = (String) image.get('url');
        album.releaseDate = (String) item.get('release_date');
        Map<String, Object> links = (Map<String, Object>) item.get('external_urls');
        album.spotifyUrl = (String) links.get('spotify');
        album.totalTracks = (Integer) item.get('total_tracks');
        
        return album;
    }

}