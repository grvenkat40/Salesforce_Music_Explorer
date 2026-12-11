import { LightningElement, wire } from 'lwc';
import searchTracks from '@salesforce/apex/SpotifyService.searchTracks';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveFavouriteTrack from '@salesforce/apex/SpotifyService.saveFavouriteTrack';
import getFavourites from '@salesforce/apex/SpotifyService.getFavourites';
import removeFavourite from '@salesforce/apex/SpotifyService.removeFavourite';


export default class MusicExplorer extends LightningElement {
    
    // This block will responsible to handle the Custom Event dispatched from the Child Comp (SearctComp).
    searchText;
    selectedType;
    handleSearchDetials(event){
        console.log('Search Recieved : ', this.searchText);
        this.searchText = event.detail.searchText;
        this.selectedType = event.detail.searchType;

        if(this.selectedType === 'track'){
            this.loadTrackResults(this.searchText);
        }
    }

    // Below code will handle retrieving Music tracks from the Apex Spotify
    tracks = [];
    isLoading = false;
    searchResultMsg = '';
    
    async loadTrackResults(query){
        const userTxt = query.trim();
        if(!userTxt || this.isLoading) return;

        this.isLoading = true;
        this.tracks = [];
        this.searchResultMsg = '';
        

        try{
            const page = await searchTracks({searchText : userTxt, pageNumber : 1});
            this.tracks = page.cards;
            this.searchResultMsg = this.tracks.length ? `${this.tracks.length} tracks returned` : 'No tracks found. try another name.';
        }catch(error){
            console.error('Spotify search failed:', error.body?.message ?? error.message, error);
            this.searchResultMsg = error.body?.message || 'Could not search Spotify.';
        }finally{
            this.isLoading = false;
        }
        

    }

    //This function will handle track click and pass the id's of artist and album to the right comp.c/albumBaseComp.
    artistId;
    albumId;
    trackId;
    selectedTrack;
    handleTrackClick(event){
        this.artistId = event.detail.artistId;
        this.albumId = event.detail.albumId;
        this.trackId = event.detail.trackId;
        // alert(`from Parent Artist : ${this.artistId}, Album : ${this.albumId} track ID : ${this.trackId}`);
        this.selectedTrack = this.tracks.find(
            track => track.spotifyTrackId === this.trackId
        );
    }

    // Here we are handling Favourite tracks save, remove and get Favourite tracks.
    favourites = [];
    favouritesWired;
    favouritesError = '';
    favouriteMessage = '';
    isUpdatingFavourite = false;

    //This function is mainly for saving and removing the favourite tracks from the list.
    async handleFavouriteToggle(event){
        const trackId = event.detail;
        if (!trackId || this.isUpdatingFavourite) return;
        this.isUpdatingFavourite = true;
        this.favouriteMessage = '';
        //Find out whether the track is already saved or not in the user specific list;
        const saved = this.favourites.find(
            fav => fav.spotifyTrackId === trackId
        );

        try{
            if(saved){
                const removed = await removeFavourite({favouriteId : saved.favouriteId});
                this.favouriteMessage = removed
                ? `Removed ${saved.trackName} from My Favourites.`
                : 'This favourite was already removed.';
                this.showToast('Removed', this.favouriteMessage, 'warning');

            }else{
                const track = this.tracks.find(
                    item => item.spotifyTrackId === trackId
                );
                if(!track){
                    this.favouriteMessage = 'Could not find this track in the results.';
                    return;
                }
                await this.handleSaveFavourite(track);
                // this.favouriteMessage = `Saved “${track.trackName}” to My Favourites.`;
            }
            await this.refreshFavourites();
        }catch(error){
            this.favouriteMessage =
            error.body?.message;
            console.log(this.favouriteMessage);
        }finally{
            this.isUpdatingFavourite = false;
        }

    }

    //here wire with property is used to get the favourites based on the current user log in.
    @wire(getFavourites)
    wiredFavourite(result){
        this.favouritesWired = result;
        if(result.data){
            this.favourites = result.data;
            this.favouritesError = '';
        }else if(result.error){
            this.favouriteMessage = result.error.body?.message || 'Could not load your favourites.';
        }
    }

    // get isSelectedTrackSaved(){
    //     return this.favourites.some(fav => fav.spotifyTrackId == this.selectedTrack?.spotifyTrackId);
    // }

    // get saveButtonLabel(){
    //     return this.isSelectedTrackSaved ? 'In My Favourites' : 'Add to Favourites';
    // }

    // get saveButtonDisabled() {
    //     return !this.selectedTrack || this.isSelectedTrackSaved || this.isUpdatingFavourite;
    // }

    // THis async JS function will handle favourite track saveing.
    async handleSaveFavourite(track){
        // if(this.saveButtonDisabled) return;
        // const track = this.selectedTrack;
        this.isUpdatingFavourite = true;
        this.favouriteMessage = '';

        try{
            await saveFavouriteTrack({track});
            this.favouriteMessage = `Saved “${track.trackName}” to My Favourites.`;
            this.showToast('Saved', this.favouriteMessage, 'success');
        }catch(error){
            this.favouriteMessage = error.body?.message || 'Could not save this track.';
            this.showToast('Error', this.favouriteMessage, 'error');
        }finally {
            this.isUpdatingFavourite = false;
        }
    }



    //This fucntion is responsible for removing selected track from the favourite list if it is existed.
    // async handleRemoveFavourite(event){
    //     if(this.isUpdatingFavourite) return;
    //     const favouriteId = event.currentTarget.dataset.id;
    //     this.isUpdatingFavourite = true;
    //     this.favouriteMessage = '';
    //     try{
    //         const removed = await removeFavourite({favouriteId});
    //         this.favouriteMessage = removed ? 'Track removed from my Favourites' : 'This track was already removed';
    //         await this.refreshFavourites();
    //     }catch(error){
    //         this.favouriteMessage = error.body?.message || 'Could not remove this track.';
    //     } finally {
    //         this.isUpdatingFavourite = false;
    //     }
    // }

    async refreshFavourites(){
        try{
            await refreshApex(this.favouritesWired);
        }catch(error){
            this.favouriteMessage += ' Reload the page to refresh the list.';
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }           

}