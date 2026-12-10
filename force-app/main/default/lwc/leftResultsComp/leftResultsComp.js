import { LightningElement, api } from 'lwc';

export default class RightResultsComp extends LightningElement {
    @api searchText;
    @api selectedType;
    @api tracks = [];

    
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


    handleTrackClick(event){
        // const trackId = event.currentTarget.dataset.id;
        const artistId = event.currentTarget.dataset.artist;
        const albumId = event.currentTarget.dataset.album;
        const trackId = event.currentTarget.dataset.track;
        // alert(`From LEft Artist : ${artistId}, Album : ${albumId}`);
        this.dispatchEvent(
            new CustomEvent('trackclick', {
                detail : {'artistId' : artistId, 'albumId' : albumId, 'trackId' : trackId}
            })
        );
    }

}