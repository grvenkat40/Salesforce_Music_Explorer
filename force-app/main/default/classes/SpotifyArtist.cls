public with sharing class SpotifyArtist {

    @AuraEnabled public String artistId {get; set;}
    @AuraEnabled public String artistName {get; set;}
    @AuraEnabled public String artistImgUrl {get; set;}
    @AuraEnabled public String spotifyUrl { get; set; }

    public static SpotifyArtist fromSpotityArtist(Map<String, Object> artist){
        SpotifyArtist art = new SpotifyArtist();
        art.artistId = (String) artist.get('id');
        art.artistName = (String) artist.get('name');
        List<Object> images = (List<Object>) artist.get('images');
        if (images != null && !images.isEmpty()) {
            Map<String, Object> image = (Map<String, Object>) images[0];
            art.artistImgUrl = (String) image.get('url');
        }
        Map<String,Object> links = (Map<String, Object>) artist.get('external_urls');
        if(links != null){
            art.spotifyUrl = (String) links.get('spotify');
        }
        return art;
    }

}