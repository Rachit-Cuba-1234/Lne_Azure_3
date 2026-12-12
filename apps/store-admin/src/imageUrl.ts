// Product images are stored as "/catnip.jpg"; the app is served under a sub-path, so prefix it.
export const imageUrl = (image?: string): string =>
  image?.startsWith('/') ? `${import.meta.env.BASE_URL}${image.slice(1)}` : (image ?? '')
