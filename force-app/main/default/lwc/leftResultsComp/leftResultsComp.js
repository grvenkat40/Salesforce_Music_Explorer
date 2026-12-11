import { LightningElement, api } from 'lwc';

export default class RightResultsComp extends LightningElement {
    @api searchText;
    @api selectedType;
    @api tracks = [];
    @api favourites = [];
    @api favBusy = false;

    get hasTracks(){
        return this.cardWithFavourite?.length > 0;
    }

    //This getter methonds helps us to get the tracks for the HTML element.
    get trackCards(){
        return this.tracks.map(track =>{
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

}