import { LightningElement } from 'lwc';
import searchTracks from '@salesforce/apex/SpotifyService.searchTracks';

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

}