import { LightningElement, api } from 'lwc';

export default class RightResultsComp extends LightningElement {
    @api searchText;
    @api selectedType;
    @api results = [];
    @api favourites = [];
    @api favBusy = false;

    @api pageNumber = 1;
    @api hasNext = false;
    @api hasPrev = false;
    @api resultRange ='';
    @api isLoading = false;

    get hasResults(){
        return this.results?.length > 0;
    }

    get isArtistSearch() {
        return this.selectedType === 'artist';
    }

    get isAlbumSearch() {
        return this.selectedType === 'album';
    }                
    
    get resultsHeading() {
        if (this.isArtistSearch) return 'Artist Results';
        if (this.isAlbumSearch) return 'Album Results';
        return 'Track Results';
    }

    //This getter methonds helps us to get the tracks for the HTML element.
    get trackCards(){
        return this.results.map(track =>{
            let durationLabel = '';
            if(track.durationMs != null){
                const seconds = Math.floor(track.durationMs / 1000);
                const minutes = Math.floor(seconds / 60);
                const remainingSeconds = String(seconds % 60).padStart(2, '0');
                durationLabel = `${minutes}:${remainingSeconds}`;
            }
            return { ...track, durationLabel };
        });
    }

    //this getter methods will help us to apply the favourite mark to the tracks.c/albumBaseComp
    get cardWithFavourite(){
        const savedTrackIds = new Set(
            this.favourites.map(fav => fav.spotifyTrackId)
        );
        return this.trackCards.map(track => {
            const isSaved = savedTrackIds.has(track.spotifyTrackId);
            const isSelected = this.selectedTrack === track.spotifyTrackId;
            return {
                ...track,
                isSaved,
                favouriteVariant: isSaved ? 'success' : 'neutral',
                favouriteLabel: isSaved ? '★ Saved' : '☆ Favourite',
                cardClass : isSelected ? 'trackCard selectedCard' : 'trackCard'
            }
        });
    }

    selectedArtist;
    get artistCards(){
        return this.results.map(artist => ({
            ...artist,
            cardClass : artist.artistId === this.selectedArtist ? 'artistCard selectedCard' : 'artistCard'
        }));
    }

    selectedAlbum;
    get albumCards(){
        return this.results.map(album => ({
            ...album,
            cardClass : album.albumId === this.selectedAlbum ? 'albumCard selectedCard' : 'albumCard'
        }));
    }

    selectedTrack;
    // This fuction will be responsible for handle track track play button click
    handleTrackClick(event){
        // const trackId = event.currentTarget.dataset.id;
        const artistId = event.currentTarget.dataset.artist;
        const albumId = event.currentTarget.dataset.album;
        const trackId = event.currentTarget.dataset.track;
        this.selectedTrack = trackId;
        // alert(`From LEft Artist : ${artistId}, Album : ${albumId}`);
        this.dispatchEvent(
            new CustomEvent('trackclick', {
                detail : {'artistId' : artistId, 'albumId' : albumId, 'trackId' : trackId}
            })
        );
    }

    handleArtistClick(event){
        const artistId = event.currentTarget.dataset.artist;
        this.selectedArtist = artistId;
        const albumId = null;
        // alert(this.artistId);
        this.dispatchEvent(
            new CustomEvent('artistsclick', {
                detail : {'artistId' : artistId, 'albumId' : albumId}
            })
        );
    }

    handleAlbumClick(event){
        const albumId = event.currentTarget.dataset.album;
        this.selectedAlbum = albumId;
        const artistId = event.currentTarget.dataset.artist;
        // alert(artistId);
        this.dispatchEvent(
            new CustomEvent('albumclick', {
                detail : {
                    'album' : albumId,
                    'artist' : artistId 
                }
            })
        );
    }

    // This function will be responsible for handle favourite track
    
    handleFavouriteClick(event){
        event.stopPropagation();
        const trackId = event.currentTarget.dataset.id;
        console.log('Favourite clicked for track:', trackId);
        // alert(trackId);
        this.dispatchEvent(
            new CustomEvent('favouritetoggle', {detail : trackId})
        );

    }

    //This code will be responsible for pagination.
    get previousDisabled(){
        return this.isLoading || this.pageNumber <= 1;
    }

    get nextDisabled(){
        return this.isLoading || !this.hasNext;
    }

    handlePageClick(event){
        const dir = event.currentTarget.dataset.direction;
        const reqPage = dir == 'next' ? this.pageNumber + 1 : this.pageNumber - 1;
        this.dispatchEvent(
            new CustomEvent('pagechange', {detail : reqPage})
        );
    }

}