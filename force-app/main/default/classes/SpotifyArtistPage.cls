public with sharing class SpotifyArtistPage {
    @AuraEnabled public List<SpotifyArtist> artists {get; set;}
    @AuraEnabled public Boolean hasNext {get; set;} 
}