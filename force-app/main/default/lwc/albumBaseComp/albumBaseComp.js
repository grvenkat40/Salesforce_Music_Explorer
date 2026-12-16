import { LightningElement, api, wire } from 'lwc';
import getAlbumDetails from '@salesforce/apex/SpotifyService.getAlbumDetails';
import getArtistsAlbumList from '@salesforce/apex/SpotifyService.getArtistsAlbumList';

export default class AlbumBaseComp extends LightningElement {
    @api albumId;
    albumLists;
    @api artistId;
    @wire(getAlbumDetails, {albumId : '$albumId', trackOffset : 0})wiredAlbum;
    
    @wire(getArtistsAlbumList, {artistId : '$artistId'})
    wiredAlbumList({data, error}){
        if(data){
            this.albumLists = data;
        }else if(error){
            alert(`Error While loading album list ${error.body?.message}`);
            console.error(error.body?.message || error.message);
            console.error('Booom');
        }
    }
}