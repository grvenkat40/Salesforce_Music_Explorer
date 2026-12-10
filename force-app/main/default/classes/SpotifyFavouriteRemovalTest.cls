@isTest
public with sharing class SpotifyFavouriteRemovalTest {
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
}