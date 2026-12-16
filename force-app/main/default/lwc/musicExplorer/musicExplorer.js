import { LightningElement, wire } from 'lwc';
import searchTracks from '@salesforce/apex/SpotifyService.searchTracks';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveFavouriteTrack from '@salesforce/apex/SpotifyService.saveFavouriteTrack';
import getFavourites from '@salesforce/apex/SpotifyService.getFavourites';
import removeFavourite from '@salesforce/apex/SpotifyService.removeFavourite';
import searchArtist from '@salesforce/apex/SpotifyService.searchArtist';
import searchAlbum from '@salesforce/apex/SpotifyService.searchAlbum';


export default class MusicExplorer extends LightningElement {
    
    // This block will responsible to handle the Custom Event dispatched from the Child Comp (SearctComp).
    searchText;
    selectedType;
    searchRequestId = 0;

    results = [];

    get tracks(){
        return this.selectedType === 'track' ? this.results : [];
    }

    handleSearchDetials(event){
        console.log('Search Recieved : ', this.searchText);
        this.searchText = event.detail.searchText;
        this.selectedType = event.detail.searchType;

        this.activeTrackQuery = this.searchText;
        this.pageNumber = 1;
        this.hasNext = false;
        this.results = [];


        this.loadSearchResults(1);
    }

    // Below code will handle retrieving Music tracks from the Apex Spotify
    // tracks = [];
    isLoading = false;
    searchResultMsg = '';


    pageNumber = 1;
    hasNext = false;
    activeTrackQuery = '';
    
    // The left component sends the requested page number in event.detail.
    handlePageChange(event){
        const requestedPage = event.detail;
        if (this.isLoading || !this.activeTrackQuery) return;

        const canGoBack = this.pageNumber > 1 && requestedPage === this.pageNumber - 1;
        const canGoNext = this.hasNext && requestedPage === this.pageNumber + 1;
        
        if (canGoBack || canGoNext) {
            this.loadSearchResults(requestedPage);
        }
    }

    async loadSearchResults(requestedPage){
        const userTxt = this.searchText.trim();
        const type = this.selectedType;
        if(!userTxt || this.isLoading) return;

        const requestId = ++this.searchRequestId;
        this.isLoading = true;
        // this.tracks = [];
        this.searchResultMsg = '';
        

        try{
            let page;
            let items;
            if(type === 'track'){
                page = await searchTracks({searchText : userTxt, pageNumber : requestedPage});
                items = page.cards;
            }else if(type == 'artist'){
                page = await searchArtist({artistText : userTxt, pageNumber : requestedPage});
                items = page.artists;
            }else if(type === 'album'){
                page = await searchAlbum({albumText : userTxt, pageNumber : requestedPage});
                items = page.albums;
            }else{
                this.searchResultMsg = 'Choose Track, Artist, or Album.';
                return;
            }
            
            // A newer search may have started while Apex was responding.
            if (requestId !== this.searchRequestId) return;

            this.results = items;
            this.pageNumber = requestedPage;
            this.hasNext = page.hasNext;
            this.searchResultMsg = this.results.length ? `${this.results.length} results returned` : 'No results found. try another name.';
        }catch(error){
            console.error('Spotify search failed:', error.body?.message ?? error.message, error);
            this.searchResultMsg = error.body?.message || 'Could not search Spotify.';
        }finally{
            if (requestId === this.searchRequestId) {
                this.isLoading = false;
            }
        }
    }

    get resultRange(){
        if(!this.results.length) return;
        const pageSize = 10;
        const first = (this.pageNumber - 1) * pageSize + 1;
        const last = first + this.results.length - 1;
        return `${first} – ${last}`;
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
        this.selectedTrack = this.results.find(
            track => track.spotifyTrackId === this.trackId
        );
    }

    //This fuction will be responsible for passing the selected album and artist Id to the sibling component.
    // selectedAlbum;
    // selectedAlbumArtist;
    handleAlbumClick(event){
        this.albumId = event.detail.album;
        this.artistId = event.detail.artist;
    }

    handleArtistClick(event){
        this.artistId = event.detail.artistId;
        this.albumId = event.detail.albumId;
        // alert(this.artistId);
    }

    // Here we are handling Favourite results save, remove and get Favourite results.
    favourites = [];
    favouritesWired;
    favouritesError = '';
    favouriteMessage = '';
    isUpdatingFavourite = false;

    //This function is mainly for saving and removing the favourite results from the list.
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
                const track = this.results.find(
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

    // get isSelectedresultsaved(){
    //     return this.favourites.some(fav => fav.spotifyTrackId == this.selectedTrack?.spotifyTrackId);
    // }

    // get saveButtonLabel(){
    //     return this.isSelectedresultsaved ? 'In My Favourites' : 'Add to Favourites';
    // }

    // get saveButtonDisabled() {
    //     return !this.selectedTrack || this.isSelectedresultsaved || this.isUpdatingFavourite;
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