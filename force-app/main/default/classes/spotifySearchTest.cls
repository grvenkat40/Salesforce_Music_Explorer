@IsTest
public with sharing class spotifySearchTest {
    private class searchMock implements HttpCalloutMock{
        private Integer statusCode;
        private Map<String, Object> responseBody;
        String expectedEndpoint;

        searchMock(Integer statusCode, Map<String, Object> responseBody){
            this(statusCode, responseBody, 'callout:Spotify_API/v1/search');
        }
        searchMock(Integer statusCode, Map<String, Object> responseBody, String expectedEndpoint) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
            this.expectedEndpoint = expectedEndpoint;
        }
        public HttpResponse respond(HttpRequest req){
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-type', 'application/json');
            if(req.getEndpoint() == 'callout:Spotify_Accounts/api/token'){
                Assert.areEqual('POST', req.getMethod());
                res.setStatusCode(200);
                res.setBody('{"access_token":"test-token","expires_in":3600,"token_type":"Bearer"}');
                return res;
            }

            Assert.areEqual('GET', req.getMethod());
            Assert.areEqual(expectedEndpoint, req.getEndpoint().subStringBefore('?'));
            res.setStatusCode(statusCode);
            res.setBody(JSON.serialize(responseBody));
            return res;
        }
    }

    @IsTest
    static void searchTracksReturnsMappedCards(){
        String imageUrl = 'https://example.com/cover.jpg';
        Map<String, Object> track = new Map<String, Object>{
            'id' => 'track123',
            'name' => 'Get Lucky',
            'duration_ms' => 369626,
            'preview_url' => null,
            'artists' => new List<Object>{
                new Map<String, Object>{
                    'id' => 'artist123',
                    'name' => 'Daft Punk'
                }
            },
            'album' => new Map<String, Object>{
                'id' => 'album123',
                'name' => 'Random Access Memories',
                'images' => new List<Object>{
                    new Map<String, Object>{ 'url' => imageUrl }
                }
            },
            'external_urls' => new Map<String, Object>{
                'spotify' => 'https://open.spotify.com/track/track123'
            }
        };
        Map<String, Object> body = new Map<String, Object>{
            'tracks' => new Map<String, Object>{
                'items' => new List<Object>{
                    track
                },
                'next' => null
            }
        };
        Test.setMock(HttpCalloutMock.class, new searchMock(200, body));
        Test.startTest();
        SpotifyTrackPage page = SpotifyService.searchTracks('Get Lucky', 1);
        Test.stopTest();
        Assert.areEqual(1, page.cards.size(), 'Expected one track card.');
        SpotifyTrack card = page.cards[0];
        Assert.areEqual('track123', card.spotifyTrackId);
        Assert.areEqual('Get Lucky', card.trackName);
        Assert.areEqual('Daft Punk', card.artistName);
        Assert.areEqual('Random Access Memories', card.albumName);
        Assert.areEqual(imageUrl, card.imageUrl, 'Read artwork from album.images.');
        Assert.areEqual(369626, card.durationMs);
        Assert.isNull(card.previewUrl, 'This track has no preview.');
        Assert.isFalse(page.hasNext, 'This response contains only one page.');
    }

    @IsTest
    static void searchArtistReturnedMappendCards(){
        String artistId = 'dsfjpa9jf9w8';
        String imgUrl = 'https://example.com/cover.jpg';
        Map<String, Object> artistBody = new Map<String, Object>{
            'artists' => new Map<String, Object>{
                'items' => new List<Object>{
                    new Map<String, Object>{
                        'id' => artistId,
                        'name' => 'venkat',
                        'images' => new List<Object>{
                            new Map<String, Object>{
                                'url' => imgUrl
                            }
                        },
                        'external_urls' =>new Map<String, Object>{
                            'spotify' => 'https://open.spotify.com/track/track123'
                        }
                    } 
                },
                'next' => null
            }
        };

        Test.setMock(HttpCalloutMock.class, new searchMock(200, artistBody));
        Test.startTest();
        SpotifyArtistPage page = SpotifyService.searchArtist('venkat', 1);
        Test.stopTest();

        Assert.areEqual(1, page.artists.size());
        Assert.areEqual(1, page.artists.size(), 'Expected one artist card.');
        Assert.areEqual(artistId, page.artists[0].artistId);
        Assert.areEqual('venkat', page.artists[0].artistName);
        Assert.areEqual(imgUrl, page.artists[0].artistImgUrl);
        Assert.isFalse(page.hasNext, 'There is no next page.'); 
    }

    @IsTest
    static void getArtistDetailsReturnsSelectedArtist() {
        String artistId = '4tZwfgrHOc3mvqYlEYSvVi';
        String imgUrl = 'https://example.com/cover.jpg';

        Map<String, Object> artistCardBody = new Map<String, Object>{
            'id' => artistId,
            'name' => 'venkat',
            'images' => new List<Object>{
                new Map<String, Object>{ 'url' => imgUrl }
            },
            'external_urls' => new Map<String, Object>{
                'spotify' => 'https://open.spotify.com/artist/' + artistId
            }
        };

        String endpoint = 'callout:Spotify_API/v1/artists/' + artistId;
        Test.setMock(HttpCalloutMock.class, new searchMock(200, artistCardBody, endpoint));

        Test.startTest();
        SpotifyArtist artist = SpotifyService.getArtistDetails(artistId);
        Test.stopTest();

        Assert.isNotNull(artist, 'Expected details for the selected artist.');
        Assert.areEqual(artistId, artist.artistId);
        Assert.areEqual('venkat', artist.artistName);
        Assert.areEqual(imgUrl, artist.artistImgUrl);
    }

    @IsTest
    static void searchAlbumReturnedMappendCards(){
        String albumId = 'jm2880KfITCa';
        String artistId = 'stZwYlEYSvVi';
        String imageUrl = 'https://example.com/album-cover.jpg';
        String spotifyUrl = 'https://open.spotify.com/album/' + albumId;
    
        Map<String, Object> album = new Map<String, Object>{
            'id' => albumId,
            'name' => 'Random Access Memories',
            'release_date' => '2013-05-20',
            'total_tracks' => 13,
            'artists' => new List<Object>{
                new Map<String, Object>{
                    'id' => artistId,
                    'name' => 'Daft Punk'
                }
            },
            'images' => new List<Object>{
                new Map<String, Object>{ 'url' => imageUrl }
            },
            'external_urls' => new Map<String, Object>{
                'spotify' => spotifyUrl
            }
        };

        Map<String, Object> albumsBody = new Map<String, Object>{
            'albums' => new Map<String, Object>{
                'items' => new List<Object>{
                    album
                },
                'next' => null
            }
        };
        Test.setMock(HttpCalloutMock.class, new searchMock(200, albumsBody));
        Test.startTest();
        SpotifyAlbumPage page = SpotifyService.searchAlbum('Random Access Memories', 1);
        Test.stopTest();
        Assert.areEqual(1, page.albums.size(), 'Expected one album card.');
        SpotifyAlbum card = page.albums[0];

        Assert.areEqual(albumId, card.albumId);
        Assert.areEqual('Random Access Memories', card.albumName);
        Assert.areEqual(artistId, card.artistId);
        Assert.areEqual('Daft Punk', card.artistName);
        Assert.areEqual('2013-05-20', card.releaseDate);
        Assert.areEqual(13, card.totalTracks);
        Assert.areEqual(imageUrl, card.imageUrl);
        Assert.areEqual(spotifyUrl, card.spotifyUrl);
        Assert.isFalse(page.hasNext, 'There is no next page.');
    }

    @IsTest
    static void getAlbumDetailsReturnsAlbumAndTracks() {
        String albumId = '4m2880jivSbbyEGAKfITCa';
        String imageUrl = 'https://example.com/album-cover.jpg';

        Map<String, Object> artist = new Map<String, Object>{
            'id' => '4tZwfgrHOc3mvqYlEYSvVi',
            'name' => 'Daft Punk'
        };

        Map<String, Object> song = new Map<String, Object>{
            'id' => '69kOkLUCkxIZYexIgSG8rq',
            'name' => 'Get Lucky',
            'track_number' => 1,
            'disc_number' => 1,
            'duration_ms' => 369626,
            'artists' => new List<Object>{ artist },
            'preview_url' => null,
            'external_urls' => new Map<String, Object>{
                'spotify' => 'https://open.spotify.com/track/69kOkLUCkxIZYexIgSG8rq'
            }
        };

        Map<String, Object> albumBody = new Map<String, Object>{
            'id' => albumId,
            'name' => 'Random Access Memories',
            'release_date' => '2013-05-20',
            'total_tracks' => 1,
            'artists' => new List<Object>{ artist },
            'images' => new List<Object>{
                new Map<String, Object>{ 'url' => imageUrl }
            },
            'external_urls' => new Map<String, Object>{
                'spotify' => 'https://open.spotify.com/album/' + albumId
            },
            'tracks' => new Map<String, Object>{
                'items' => new List<Object>{ song },
                'offset' => 0,
                'total' => 1,
                'next' => null
            }
        };

        String endpoint = 'callout:Spotify_API/v1/albums/' + albumId;
        Test.setMock(HttpCalloutMock.class, new searchMock(200, albumBody, endpoint));

        Test.startTest();
        Object result = SpotifyService.getAlbumDetails(albumId, 0);
        Test.stopTest();

        Assert.isNotNull(result, 'Expected details for the selected album.');

        Map<String, Object> details =
            (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(result));

        Assert.areEqual(albumId, details.get('albumId'));
        Assert.areEqual('Random Access Memories', details.get('albumName'));
        Assert.areEqual('2013-05-20', details.get('releaseDate'));
        Assert.areEqual(imageUrl, details.get('imageUrl'));

        List<Object> tracks = (List<Object>) details.get('tracks');
        Assert.isNotNull(tracks, 'Expected a track list.');
        Assert.areEqual(1, tracks.size(), 'Expected one song in the album.');

        Map<String, Object> firstTrack = (Map<String, Object>) tracks[0];
        Assert.areEqual('Get Lucky', firstTrack.get('trackName'));
        Assert.isNull(details.get('nextTrackOffset'), 'All tracks were loaded.');
    }

}