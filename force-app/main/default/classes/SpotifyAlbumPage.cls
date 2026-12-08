public with sharing class SpotifyAlbumPage {
    @AuraEnabled public List<SpotifyAlbum> albums { get; set; }
    @AuraEnabled public Boolean hasNext { get; set; }
}