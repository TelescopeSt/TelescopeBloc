"
I hold the connector that renders the visualizations of Telescope with Bloc.

## Entry points

- `TLBlocConnector` generates the Bloc elements of a visualization. Telescope finds it alone, so `aVisualization open` is enough to use it.
- `TLBlocVisualization` is the view: the Bloc element that holds the nodes and the connections.

## Interactions with other packages

- *Depends on*: `Telescope-Core` for the model of the visualizations, Bloc for the elements, the events and the animations, and the project Geometry for the shapes of the nodes and of the routes.
- *Used by*: `Telescope-Bloc-Demo`, which shows and measures visualizations with me.

## Extension points

- A subclass of `TLBlocTheme` gives other colors to what surrounds a visualization.
- The shapes, the line styles and the curve styles of Telescope draw themselves with my extension methods, such as `TLSimpleShape class>>#outlineOfExtent:`, `TLLineStyle class>>#blocBorderPaint:width:` and `TLCurveStyle class>>#blocRouteFrom:to:offset:obstacles:`. A new one must implement them.
"
Class {
	#name : 'ManifestTelescopeBloc',
	#superclass : 'PackageManifest',
	#category : 'Telescope-Bloc-Manifest',
	#package : 'Telescope-Bloc',
	#tag : 'Manifest'
}
