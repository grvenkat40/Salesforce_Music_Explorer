# Salesforce Music Explorer

Music Explorer is a Salesforce project that searches Spotify’s music catalog using Apex. It currently supports a live track search from Execute Anonymous. The next milestone is a Lightning Web Component that displays the results as track cards.

## What works today

- **Spotify authentication** — `SpotifyTokenService` requests an access token using the client credentials flow.
- **Token caching** — Apex stores the token in Salesforce Org Cache and reuses it across transactions. In two consecutive runs, token retrieval made one callout on the first run and zero on the second.
- **Live track search** — An Apex GET request to Spotify’s `/v1/search` endpoint returned HTTP 200 and a track name for the query `Get Lucky` in the Indian market.
- **Track mapping** — `SpotifyTrack.fromSpotify()` turns one Spotify search result into an Apex object. It collects the track ID, title, artist names, album, duration, cover image URL, optional preview URL, and Spotify link.

## How a search works

1. Apex calls `SpotifyTokenService.getAccessToken()`.
2. The service checks Org Cache. On a cache miss, it requests a token through the `Spotify_Accounts` Named Credential.
3. Apex sends the search request through the `Spotify_API` Named Credential with the token in the authorization header.
4. Spotify returns the matches in `tracks.items`. Each item can be passed to `SpotifyTrack.fromSpotify()`.

For a collaboration, the mapper joins all artist names into one display string. For album artwork, it reads `album.images[0].url` after checking that the image list contains an entry.

## Salesforce configuration

| Component | Purpose |
| --- | --- |
| `Spotify_Accounts` | Named Credential for `https://accounts.spotify.com` |
| `Spotify_API` | Named Credential for `https://api.spotify.com` |
| `SpotifyCache1` | Platform Cache partition with Org Cache capacity |
| `local.SpotifyCache1.AccessToken` | Cache key used by the token service |

To run the integration in another Salesforce org, configure the credentials for your own Spotify app and allocate Org Cache capacity to the partition above.

## Next milestones

- Wrap the verified search callout in a reusable Apex method that returns `List<SpotifyTrack>`.
- Build an LWC with a search input and track cards.
- Connect the cards to `Favourite_Track__c` so users can save tracks.
- Add Apex tests with mocked Spotify responses.