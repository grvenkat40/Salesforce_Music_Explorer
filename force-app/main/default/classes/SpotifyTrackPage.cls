public with sharing class SpotifyTrackPage {
    @AuraEnabled public List<SpotifyTrack> cards {get; set;}
    @AuraEnabled public Boolean hasNext {get; set;}

}