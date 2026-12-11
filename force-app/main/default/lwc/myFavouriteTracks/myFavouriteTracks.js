import { LightningElement, wire } from 'lwc';
import getFavourites from '@salesforce/apex/SpotifyService.getFavourites';
import removeFavourite from '@salesforce/apex/SpotifyService.removeFavourite';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
 
export default class MyFavouriteTracks extends LightningElement {
    wiredFavourites;
    favourites = [];

    @wire(getFavourites)
    wiredFavouritesTracks(results){
        this.wiredFavourites = results;
        if(results.data){
            this.favourites = results.data;
        }else if(results.error){
            console.log(results.error.body?.getMessage);
        }
    }

    selectedTrackId;
    handleViewClick(event){
        this.selectedTrackId = event.currentTarget.dataset.id;
        // alert(this.selectedTrackId);
    }

    isRemoving = false
    favouriteMessage;
    selectedToRemove;
    selectedTrack;
    async handleRemove(event){
        if(this.isRemoving) return;

        this.selectedTrack = event.currentTarget.dataset.name;
        this.selectedToRemove = event.currentTarget.dataset.favid;
        this.isRemoving = true;
        try{
            const removed = await removeFavourite({favouriteId : this.selectedToRemove});
            this.favouriteMessage = removed
                    ? `Removed ${this.selectedTrack.trackName} from My Favourites.`
                    : 'This favourite was already removed.';
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Removed',
                    message: this.favouriteMessage,
                    variant: 'warning'
                })
            );
            try {
                await refreshApex(this.wiredFavourites);
            } catch {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Refresh needed',
                    message: 'Reload the page to see your updated favourites.',
                    variant: 'warning'
                }));
            }
        }catch(error){
            this.dispatchEvent(new ShowToastEvent({
            title: 'Could not remove favourite',
            message: error.body?.message || 'Please try again.',
            variant: 'error'
        }));
        }finally {
            this.isRemoving = false;
        }
        
        
    }
}