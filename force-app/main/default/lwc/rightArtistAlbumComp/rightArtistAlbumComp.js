import { LightningElement, api } from 'lwc';

export default class RightArtistAlbumComp extends LightningElement {

    @api artistId;
    @api albumId;

}