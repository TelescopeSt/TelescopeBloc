"
I hold a browser of the demos of Telescope rendered with Bloc, and a benchmark of the connector.

## Entry points

- `TLBlocDemoPresenter open` opens the browser, which is also in the world menu.
- `TLBlocBenchmark runAll` measures the demos of the category `benchmark`, which I add to `TLDemos`.

## Interactions with other packages

- *Depends on*: `Telescope-Bloc` for the rendering, `Telescope-Demo` for the demos and their categories, Spec for the window, and the packages `Bloc-Spec2` and `Alexandrie-Canvas` of Bloc.
"
Class {
	#name : 'ManifestTelescopeBlocDemo',
	#superclass : 'PackageManifest',
	#category : 'Telescope-Bloc-Demo-Manifest',
	#package : 'Telescope-Bloc-Demo',
	#tag : 'Manifest'
}
