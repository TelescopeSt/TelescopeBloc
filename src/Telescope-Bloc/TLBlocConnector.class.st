"
I am the connector of Telescope to Bloc.
I generate a Bloc element for each Telescope drawable of a visualization, and I add them to a TLBlocVisualization, the view of the visualization.

Window
- I open the visualization in a Bloc window.
- It uses the default host of Bloc, or the host given with #host:, for example BlHeadlessHost default to open it without a display, as the tests do.
- Closing a visualization closes its window.

Nodes
- I create the node elements (TLBlocNodeElement) with their labels, and I let the Telescope layouts place them.
- The children of a composite node are the group of its node: #define:asParentFor: puts the element of the group inside of the element of the node, and the node is as big as its children each time their layout is applied.
- The nodes of a sub-group are moved inside a TLBlocGroupElement, and a TLBlocGroup lets the layouts place the group as one node.

Connections
- I join the nodes with TLBlocNodeConnection lines, with a head, optional arrows, and a label, which I update after each layout.
- The route of a line is given by the curve style of its style sheet.
- The connections which join the same two nodes are spread (#spreadParallelConnections).

Layout updates
- The first layout is not animated and fits the visualization into the window.
- When a layout is applied again, the nodes and the groups which were already placed move smoothly to their new place during #animationDuration, 500 milliseconds by default, and the composite nodes which were expanded or collapsed grow or shrink to their new size during the same animation (#rememberSizeOf:). A zero duration disables the animation.
- The nodes which an interaction adds start from the node of the interaction and slide to their place.
- The nodes and the connections which appear in a visualization already shown fade in (#fadeIn:), and the colors of a node or of a connection whose style an interaction changes, for example to highlight it, change progressively (TTLBlocEasedColors). A zero #animationDuration turns these transitions off too.
- The visualization is fitted again into its window when a layout which is applied again moves or adds a node, unless its auto fit is turned off.

Interactions
- The mouse over, click, double click, right click, drop, moved, multi choice and simple menu, pop up, shape trigger and external trigger interactions are implemented. An element which can be clicked or double clicked shows a hand under the mouse; the other nodes show the normal cursor, also when they are in a composite which can be clicked.
- The handlers of the interactions of a drawable are remembered, and made again when its interactions change, for example because the node moved to another group: always add them with #addHandlerOn:to:for:do:.
- A click, a right click or a menu is for the innermost node under the pointer, and a click which ends the drag of a node is not a click.
- The menus of Telescope open at the mouse as Bloc elements (TLBlocMenu), and the pop up action shows its text in a TLBlocPopUpElement near the node.
- The element of a shape trigger is made by #createElementFromTrigger: and placed in its node by #placeElement:correspondingToTrigger:relativeToDrawable:. Its click, double click and right click are for the trigger, and their action for the node it triggers (#eventElementFor:targeting: and #actedDrawableFor:targeting:).
- The external trigger interactions are executed by #triggerExternal:, given the interaction or its id: something outside of the visualization, such as a button of the application, calls it.
- When an interaction changes the style of a node or of a connection, for example to highlight it, its element is made again from the style sheet, and so are the triggers of the node.

Dragging
- The user can drag the nodes: the connections follow them, a composite node always fits the children which are dragged, and a layout which is applied again puts them back.
- While a node is dragged only the connections which do not join their nodes where they are, and the ones which go around the nodes, are made again, so that a drag stays fluid with many connections.

Theme
- The colors of the window, of the toolbar, of the legend, of the menus and of the pop ups come from a TLBlocTheme, the light one by default. #theme: gives another one, such as TLBlocDarkTheme, before the visualization is opened.
- The colors of the nodes, of their labels and of the connections are the ones of the style sheet of the visualization: a theme does not change them.
- A grid of dots behind the visualization follows its panning and its zoom, in the grid color of the theme. It is shown unless the setting Grid of dots of Telescope Bloc is off (TLBlocConnector class>>#gridVisible:), and #gridVisible:, before the visualization is opened, shows it or not whatever the setting.
- The labels can have a halo, an outline of their letters in the opposite of the color of their text, to stay readable on a background close to their color. It is off unless the setting Halo around the labels of Telescope Bloc is on (TLBlocConnector class>>#labelHalo:), because it makes the drawing about twice as slow with thousands of labels, and #labelHalo:, before the visualization is opened, turns it on or off whatever the setting.

Legend
- The legend of a visualization is made of the entries of Telescope, static or dynamic, as a TLBlocLegendElement in the window, which keeps its element when the legend is made again.

Not implemented
- #generateBasicInteraction:onNode:, which nothing calls.
- The property showChildrenConnectionsOnParent, which Telescope does not implement.
- #generateClientInteraction:onDrawable:targetingDrawable:, because the client interactions are for a web browser.
- #notify:forVisualization:.
"
Class {
	#name : 'TLBlocConnector',
	#superclass : 'TLViewConnector',
	#instVars : [
		'host',
		'connections',
		'animationDuration',
		'placedElements',
		'animation',
		'animationOrigin',
		'pendingStarts',
		'runningMoves',
		'layoutReapplied',
		'interactionHandlers',
		'generatedInteractions',
		'externalInteractions',
		'connectionObstacles',
		'stableLayoutCount',
		'theme',
		'gridVisible',
		'labelHalo',
		'pendingSizes',
		'runningResizes'
	],
	#classVars : [
		'GridVisible',
		'LabelHalo'
	],
	#category : 'Telescope-Bloc-Core',
	#package : 'Telescope-Bloc',
	#tag : 'Core'
}

{ #category : 'settings' }
TLBlocConnector class >> defaultGridVisible [
	"Whether the visualizations show a grid of dots behind them, unless the setting or their connector says otherwise"

	^ true
]

{ #category : 'settings' }
TLBlocConnector class >> defaultLabelHalo [
	"Whether the labels have a halo, unless the setting or their connector says otherwise. It is off: see #labelHalo"

	^ false
]

{ #category : 'settings' }
TLBlocConnector class >> gridVisible [
	"Whether the visualizations show a grid of dots behind them, unless their connector says otherwise (see #gridVisible:). It is the setting Grid of dots of Telescope Bloc"

	^ GridVisible ifNil: [ self defaultGridVisible ]
]

{ #category : 'settings' }
TLBlocConnector class >> gridVisible: aBoolean [

	GridVisible := aBoolean
]

{ #category : 'settings' }
TLBlocConnector class >> labelHalo [
	"Whether the labels of the visualizations have a halo, unless their connector says otherwise (see #labelHalo:). It is the setting Halo around the labels of Telescope Bloc.
	A halo is an outline of the letters in the opposite of the color of the text, white around a dark text and black around a light one, which keeps a label readable on a background close to its color, such as a black label on a dark theme. It is off by default because it is slow to draw: the outline of the letters is made again at each drawing, while the letters themselves come from a cache. With a halo on each of 3000 labels, drawing the window takes about twice as long"

	^ LabelHalo ifNil: [ self defaultLabelHalo ]
]

{ #category : 'settings' }
TLBlocConnector class >> labelHalo: aBoolean [

	LabelHalo := aBoolean
]

{ #category : 'accessing' }
TLBlocConnector class >> priority [
	^ 50
]

{ #category : 'settings' }
TLBlocConnector class >> settingsOn: aBuilder [
	"The settings of Telescope Bloc, in their own group of the settings browser. The default value of a setting is the one its getter answers when it was never set"

	<systemsettings>
	(aBuilder group: #telescopeBloc)
		label: 'Telescope Bloc';
		description: 'Settings of the Bloc connector of Telescope';
		with: [
				(aBuilder setting: #gridVisible)
					target: self;
					label: 'Grid of dots';
					description: 'Show a grid of dots behind the visualizations, which follows their panning and their zoom. A connector can still show it or not with #gridVisible:'.
				(aBuilder setting: #labelHalo)
					target: self;
					label: 'Halo around the labels';
					description:
						'Draw an outline around the letters of the labels, white around a dark text and black around a light one, to keep them readable on a background close to their color. It is off by default because it is slow: with a halo on each of 3000 labels, drawing a visualization takes about twice as long. A connector can still show it or not with #labelHalo:' ]
]

{ #category : 'triggers' }
TLBlocConnector >> actedDrawableFor: aTLDrawable targeting: aTargetDrawable [
	"The drawable on which the action of an interaction is executed: the one which has the interaction, except for a trigger, whose action is for the node it triggers"

	^ (self isTrigger: aTLDrawable)
		  ifTrue: [ aTargetDrawable ]
		  ifFalse: [ aTLDrawable ]
]

{ #category : 'view' }
TLBlocConnector >> addElementConnectionInView: element [

	self view content addChild: element.
	self fadeIn: element.
	connections add: element.
	element fromNode registerConnection: element.
	element toNode registerConnection: element
]

{ #category : 'view' }
TLBlocConnector >> addElementInteractionInView: anElement [
	"The element of a trigger is already in its node, where it was placed"

	
]

{ #category : 'view' }
TLBlocConnector >> addElementLegendInView: legend [
	"The legend is in the window, not in the view, so that the zoom does not move it"

	self view legend: legend
]

{ #category : 'view' }
TLBlocConnector >> addElementLegendItemInView: legendItem [

	self flag: #TODO
]

{ #category : 'view' }
TLBlocConnector >> addElementNodeInView: element [

	self view content addChild: element.
	self fadeIn: element
]

{ #category : 'generation - interaction' }
TLBlocConnector >> addHandlerOn: anEventClass to: anElement for: aTLDrawable do: aBlock [
	"The handlers of the interactions of a drawable are remembered, to remove them when its interactions change"

	| handler |
	handler := anElement addEventHandlerOn: anEventClass do: aBlock.
	(interactionHandlers at: aTLDrawable ifAbsentPut: [ OrderedCollection new ]) add: anElement -> handler.
	^ handler
]

{ #category : 'testing' }
TLBlocConnector >> animatesTransitions [
	"The transitions are animated unless the animations of the layouts are off"

	^ animationDuration isZero not
]

{ #category : 'accessing' }
TLBlocConnector >> animationDuration [
	"The time the elements take to move to the place a layout gives them, when a layout is applied again. A zero duration places them at once"

	^ animationDuration
]

{ #category : 'accessing' }
TLBlocConnector >> animationDuration: aDuration [

	animationDuration := aDuration
]

{ #category : 'layout' }
TLBlocConnector >> applyLayoutOf: aTLGroup on: group [
	"The layouts of an update, one per group, work on the final places: the groups need the real size of what they contain. Where the items were is remembered, and #startPendingAnimation moves them once the update is done. An item is a node element or a TLBlocGroup. A layout which is applied again, and which moves or adds an item, makes the update fit the visualization into its window. The children of a composite node are in a group: its node is as big as them once they are placed. The group is told that its layout is applied, otherwise the first update after the generation applies it again and puts back the nodes which the user dragged"

	| previousPlacements |
	self settleAnimation.
	previousPlacements := self placementsOfPlacedItemsIn: group.
	aTLGroup layout on: group.
	aTLGroup layoutApplicationDone.
	group do: [ :item | placedElements add: item ].
	(previousPlacements isNotEmpty and: [ group anySatisfy: [ :item | (previousPlacements at: item ifAbsent: [ nil ]) ~= item placement ] ]) ifTrue: [ layoutReapplied := true ].
	self rememberStartsOf: group from: previousPlacements.
	self fitCompositeNodeOf: aTLGroup.
	self updateConnections
]

{ #category : 'layout' }
TLBlocConnector >> centerOf: item [
	"The center of a node element or of a TLBlocGroup, where the layouts of Telescope place it. It is not #center of the rectangle, which rounds it to whole pixels"

	| rectangle |
	rectangle := item encompassingRectangle.
	^ rectangle origin + (rectangle extent / 2)
]

{ #category : 'generation - interaction' }
TLBlocConnector >> closePopUpOf: anElement [
	"Only the pop up shown for the element is closed: another one may have been shown since"

	(TLBlocPopUpElement shownIn: anElement space root) ifNotNil: [ :popUp | popUp owner == anElement ifTrue: [ popUp removeFromParent ] ]
]

{ #category : 'initialization' }
TLBlocConnector >> closeVisualization [
	"Closes the window of the visualization"

	view space ifNotNil: [ :space | space close ]
]

{ #category : 'animation' }
TLBlocConnector >> colorTransitionDuration [
	"The time the colors of a node or of a connection take to change when an interaction changes its style, for example to highlight it"

	^ 150 milliSeconds
]

{ #category : 'layout' }
TLBlocConnector >> compositeNodeOfGroup: aTLGroup [
	"The composite node whose children are in the group, or nil: the group of a visualization has no parent"

	^ aTLGroup parent ifNotNil: [ :parent |
			  parent isCompositeNode
				  ifTrue: [ parent ]
				  ifFalse: [ nil ] ]
]

{ #category : 'view' }
TLBlocConnector >> configView [
	"The connections follow the nodes the user drags"

	^ TLBlocVisualization new
		  theme: self theme;
		  gridVisible: self gridVisible;
		  onNodesMovedDo: [ self updateOutdatedConnections ];
		  yourself
]

{ #category : 'accessing' }
TLBlocConnector >> connectionHeadShapesAvailableForConnector [
	"Every shape can be the head of a connection, since the head is drawn from the outline of the shape"

	^ TLSimpleShape allSubclasses
]

{ #category : 'accessing' }
TLBlocConnector >> connectionObstacles [
	^ connectionObstacles
]

{ #category : 'accessing' }
TLBlocConnector >> connections [
	^ connections
]

{ #category : 'generation - connection' }
TLBlocConnector >> createElementConnection: aTLConnection From: fromNode to: toNode [

	^ (TLBlocNodeConnection from: (self elementFromTLDrawable: fromNode) to: (self elementFromTLDrawable: toNode))
		  customizeFromConnection: aTLConnection;
		  yourself
]

{ #category : 'generation - interaction' }
TLBlocConnector >> createElementFromTrigger: aTLShapeTrigger [
	"A trigger is a small node element with the style of the trigger. It has a label when its style gives one, such as the + and - of the default trigger of a composite node. It is a child of the element of its node, so that it follows it"

	| element |
	element := TLBlocNodeElement new
		           customizeFromNode: aTLShapeTrigger;
		           yourself.
	(self labelElementOf: aTLShapeTrigger) ifNotNil: [ :label | element addChild: label ].
	^ element
]

{ #category : 'generation - legend' }
TLBlocConnector >> createElementLegendItemFrom: aTLLegendItem [

	self flag: #TODO
]

{ #category : 'generation - node' }
TLBlocConnector >> createElementNodeFromNode: aNode [
	"The node has a label unless its style gives none. The style sheet of the node is computed once: it merges the ones of its parents, and a visualization has thousands of nodes"

	| blocElement styleSheet |
	styleSheet := aNode effectiveStyleSheet.
	blocElement := TLBlocNodeElement new.
	blocElement customizeFromNode: aNode styleSheet: styleSheet.
	(self labelElementOf: aNode styleSheet: styleSheet) ifNotNil: [ :label | blocElement addChild: label ].
	^ blocElement
]

{ #category : 'generation - group' }
TLBlocConnector >> createGroup: aTLGroup with: anObject [
	"The root group stays flat in the view. The nodes of a sub-group are moved inside the element of the group, which is added to the view and placed as one node by the layout of its parent"

	| group |
	aTLGroup parent ifNil: [ ^ anObject ].
	group := TLBlocGroup withElements: anObject.
	self addElementNodeInView: group asBlocElement.
	^ group
]

{ #category : 'generation - legend' }
TLBlocConnector >> createLegendFrom: legendItems [
	"The legend is a box with the elements of its entries, one above the other"

	^ TLBlocLegendElement new
		  theme: self theme;
		  entries: legendItems;
		  yourself
]

{ #category : 'generation - interaction' }
TLBlocConnector >> createMenuFor: aTLDrawable [
	"The menu of a drawable opens at the mouse when its element is clicked with the secondary button. The position of the event is the one in the window, where the menu is placed. The press is for the innermost node under the pointer. Telescope fills the menu with the entries of the menu interactions of the drawable. A drawable which has a right click interaction does that instead: its menu only reminds that the right click does something"

	<ignoreChanelCleaners: #( ChanelRemoveUnecesaryNotCleaner )>
	| menu element |
	menu := TLBlocMenu new.
	menu theme: self theme.
	element := self elementFromTLDrawable: aTLDrawable.
	self
		addHandlerOn: BlMouseDownEvent
		to: element
		for: aTLDrawable
		do: [ :event |
				(event button = BlMouseButton secondary and: [
					 (self event: event isForElement: element) and: [ menu isEmpty not and: [ (aTLDrawable allInteractions anySatisfy: [ :interaction | interaction kind = #rightClick ]) not ] ] ]) ifTrue: [
					menu openIn: element space at: event position ] ].
	^ menu
]

{ #category : 'generation - node' }
TLBlocConnector >> define: parentCompositeElement asParentFor: aGroupOfChildren [
	"The element of the group of the children goes inside of the element of the composite node"

	parentCompositeElement adoptChildren: aGroupOfChildren
]

{ #category : 'generation - legend' }
TLBlocConnector >> dynamicLegendEntry: aDynamicEntry swatchFor: aBlock [
	"An entry with a row for each description of the entry, in the order of the descriptions. The swatch of a row comes from the first node with the description"

	| element |
	element := TLBlocLegendEntryElement new.
	aDynamicEntry obtainAssociations keysAndValuesDo: [ :description :nodes | element addRow: (aBlock value: nodes first) label: description asString ].
	^ element
]

{ #category : 'animation' }
TLBlocConnector >> easeColorsOf: anElement [
	"The colors of the element go progressively to the ones its style now gives"

	self animatesTransitions ifTrue: [ anElement easeColorsDuring: self colorTransitionDuration ]
]

{ #category : 'testing' }
TLBlocConnector >> event: aMouseEvent isForElement: anElement [
	"The mouse events go up from the element under the pointer to its parents, which are the nodes which contain it. An event is for the nearest node or connection from the element under the pointer: the label of a node is for the node, and the children of a composite node are not for the composite"

	| current |
	current := aMouseEvent target.
	[ current isNotNil ] whileTrue: [
			(current class = TLBlocNodeElement or: [ current class = TLBlocNodeConnection ]) ifTrue: [ ^ current == anElement ].
			current := current parent ].
	^ true
]

{ #category : 'triggers' }
TLBlocConnector >> eventElementFor: aTLDrawable targeting: aTargetDrawable [
	"The element which gets the events of the interactions of the drawable: the one of the target, except for a trigger, whose interactions are for its own element"

	^ self elementFromTLDrawable: ((self isTrigger: aTLDrawable)
			   ifTrue: [ aTLDrawable ]
			   ifFalse: [ aTargetDrawable ])
]

{ #category : 'layout' }
TLBlocConnector >> executeAnimatingFrom: anElement do: aBlock [
	"The nodes which the action adds appear where the element is, and slide to the place of the layout"

	animationOrigin := self centerOf: anElement.
	aBlock ensure: [ animationOrigin := nil ]
]

{ #category : 'animation' }
TLBlocConnector >> fadeDuration [
	"The time a node or a connection which appears in a visualization already shown takes to become opaque"

	^ 200 milliSeconds
]

{ #category : 'animation' }
TLBlocConnector >> fadeIn: anElement [
	"An element which appears in a visualization already shown, for example the node an interaction adds, becomes opaque progressively. The ones of the first display appear at once, with the window"

	(self animatesTransitions and: [ view isNotNil and: [ view isAttachedToSceneGraph ] ]) ifFalse: [ ^ self ].
	anElement opacity: 0.
	anElement addAnimation: (BlOpacityAnimation new
			 opacity: 1;
			 duration: self fadeDuration;
			 yourself)
]

{ #category : 'updating' }
TLBlocConnector >> fitAgainWhenTheNodesAreMeasured [
	"The new nodes have no labels measured yet when the visualization is first fitted. It is fitted again when they are: at the next layout of the view, or when the animation is done, because the nodes are not at their final place before. Nothing happens when the auto fit was turned off in the meantime"

	animation
		ifNil: [ view fitOnNextLayoutIfAutoFit ]
		ifNotNil: [ :current | current onFinishedDo: [ view autoFitOnLayout ifTrue: [ view fitIntoWindow ] ] ]
]

{ #category : 'layout' }
TLBlocConnector >> fitCompositeNodeOf: aTLGroup [
	"A composite node has the size of the group of its children, which a layout has just placed"

	(self compositeNodeOfGroup: aTLGroup) ifNotNil: [ :composite |
			self
				elementFromTLDrawable: composite
				ifPresent: [ :compositeElement |
						self rememberSizeOf: compositeElement.
						compositeElement fitToChildren ]
				ifNone: [ ] ]
]

{ #category : 'animation' }
TLBlocConnector >> forgetAnimation [
	"The animation is done: the items are at their place and their size, and a layout which starts now has nothing to settle"

	animation := nil.
	runningMoves := nil.
	runningResizes := nil
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateBasicInteraction: aTLInteraction onNode: aTLNode [
	self shouldBeImplemented
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateClickInteraction: aTLClickInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	"The action of the interaction is executed when the element of the target is clicked, unless the click ends the drag of the node. The click is for the innermost node under the pointer, and the element shows a hand under it: a composite node does not get the clicks of its children. The action of a pop up is not executed: a click shows the text near the element, and the next click hides it. The interaction of a trigger is for the element of the trigger, and its action for the node of the trigger"

	| element acted |
	element := self eventElementFor: aTLDrawable targeting: aTargetDrawable.
	acted := self actedDrawableFor: aTLDrawable targeting: aTargetDrawable.
	element mouseCursor: Cursor webLink.
	aTLClickInteraction action isPopUp ifTrue: [
			^ self
				  addHandlerOn: BlClickEvent
				  to: element
				  for: aTargetDrawable
				  do: [ :event | ((self event: event isForElement: element) and: [ element wasDragged not ]) ifTrue: [ self togglePopUpOf: aTLClickInteraction action for: aTargetDrawable ] ] ].
	self
		addHandlerOn: BlClickEvent
		to: element
		for: aTargetDrawable
		do: [ :event |
				((self event: event isForElement: element) and: [ element wasDragged not ]) ifTrue: [
					self executeAnimatingFrom: (self elementFromTLDrawable: acted) do: [ self executeInteraction: aTLClickInteraction forDrawable: acted ] ] ]
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateDoubleClickInteraction: aTLDoubleClickInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	"The action of the interaction is executed when the element of the target is double clicked. The double click is for the innermost node under the pointer, and the element shows a hand under it, like the click"

	| element acted |
	element := self eventElementFor: aTLDrawable targeting: aTargetDrawable.
	acted := self actedDrawableFor: aTLDrawable targeting: aTargetDrawable.
	element mouseCursor: Cursor webLink.
	self
		addHandlerOn: BlDoubleClickEvent
		to: element
		for: aTargetDrawable
		do: [ :event |
			(self event: event isForElement: element) ifTrue: [ self executeAnimatingFrom: (self elementFromTLDrawable: acted) do: [ self executeInteraction: aTLDoubleClickInteraction forDrawable: acted ] ] ]
]

{ #category : 'generation - interactions' }
TLBlocConnector >> generateDropInteraction: aTLDropInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	"The action of the interaction is executed with the node which the user dropped on the element of the target, as the parameter"

	self
		addHandlerOn: TLBlocNodeDropEvent
		to: (self elementFromTLDrawable: aTargetDrawable)
		for: aTargetDrawable
		do: [ :event | self executeInteraction: aTLDropInteraction parameter: (self tlDrawableFromElement: event dropped) forDrawable: aTLDrawable ]
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateExternalTriggerInteraction: anExternalTriggerInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	"The interaction does not wait for an event of the window: something outside of the visualization, such as a button, asks for it with #triggerExternal:. It is remembered with the drawable it is for"

	(externalInteractions at: aTLDrawable ifAbsentPut: [ OrderedCollection new ]) add: anExternalTriggerInteraction
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateInteractionsOf: aDrawable targetingDrawable: aTargetDrawable [
	"The interactions of the drawable are remembered, to know later whether they changed: a node which moved to another group has the interactions of that group"

	super generateInteractionsOf: aDrawable targetingDrawable: aTargetDrawable.
	generatedInteractions at: aDrawable put: aDrawable allInteractions asArray
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateMouseOverInteraction: aTLMouseOverInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	"The action of the interaction is executed when the mouse enters the element of the target, and reversed when it leaves it. The action of a pop up is not executed: the text is shown near the element while the mouse is over it"

	| element |
	element := self elementFromTLDrawable: aTargetDrawable.
	aTLMouseOverInteraction action isPopUp ifTrue: [
			self
				addHandlerOn: BlMouseEnterEvent
				to: element
				for: aTargetDrawable
				do: [ :event | self showPopUpOf: aTLMouseOverInteraction action for: aTargetDrawable ].
			^ self
				  addHandlerOn: BlMouseLeaveEvent
				  to: element
				  for: aTargetDrawable
				  do: [ :event | self closePopUpOf: element ] ].
	self
		addHandlerOn: BlMouseEnterEvent
		to: element
		for: aTargetDrawable
		do: [ :event | self executeAnimatingFrom: element do: [ self executeRegularInteraction: aTLMouseOverInteraction forDrawable: aTLDrawable ] ].
	self
		addHandlerOn: BlMouseLeaveEvent
		to: element
		for: aTargetDrawable
		do: [ :event | self executeReverseInteraction: aTLMouseOverInteraction forDrawable: aTLDrawable ]
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateMovedInteraction: aTLNodeMovedInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	"The action of the interaction is executed with the center of the node when the user drops it after dragging it"

	self
		addHandlerOn: TLBlocNodeMovedEvent
		to: (self elementFromTLDrawable: aTargetDrawable)
		for: aTargetDrawable
		do: [ :event | self executeInteraction: aTLNodeMovedInteraction parameter: event position forDrawable: aTLDrawable ]
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateMultiChoiceMenuInteraction: aTLMultiChoiceMenuInteraction onDrawable: aTLDrawable targeting: aTargetDrawable [
	"An entry of the menu of the drawable opens a submenu with the choices of the interaction. Choosing one executes the action with the target and the choice"

	| menu |
	menu := self menuInteractionByDrawable at: aTLDrawable ifAbsentPut: [ self createMenuFor: aTLDrawable ].
	menu
		add: aTLMultiChoiceMenuInteraction title
		choices: [ aTLMultiChoiceMenuInteraction choicesListForDrawable: aTargetDrawable ]
		display: [ :choice | aTLMultiChoiceMenuInteraction displayBlock value: choice ]
		chosen: [ :index | self executeChoice: index interaction: aTLMultiChoiceMenuInteraction forDrawable: aTargetDrawable ]
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateNodeBackgroundLegendEntry: aTLNodeBackgroundLegendEntry [
	"A row for each description, with the background of the first node which has it"

	^ self
		  dynamicLegendEntry: aTLNodeBackgroundLegendEntry
		  swatchFor: [ :node | TLBlocLegendSwatch color: (self elementFromTLDrawable: node) background paint color outline: self theme swatchOutlineColor ]
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateNodeBorderColorLegendEntry: aTLNodeBorderColorLegendEntry [
	"A row for each description, with the border color of the first node which has it"

	^ self dynamicLegendEntry: aTLNodeBorderColorLegendEntry swatchFor: [ :node | TLBlocLegendSwatch borderColor: (self elementFromTLDrawable: node) border paint color ]
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateNodeShapeLegendEntry: aTLNodeShapeLegendEntry [
	"A row for each description, with the shape and the colors of the first node which has it"

	^ self dynamicLegendEntry: aTLNodeShapeLegendEntry swatchFor: [ :node |
			  | element |
			  element := self elementFromTLDrawable: node.
			  TLBlocLegendSwatch shape: (element valueOf: #shape forNode: node) background: element background paint color border: element border paint color ]
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generatePopupInteraction: aTLPopupInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	self shouldBeImplemented
]

{ #category : 'generation - interaction' }
TLBlocConnector >> generateRightClickInteraction: aTLRightClickInteraction onDrawable: aTLDrawable targetingDrawable: aTargetDrawable [
	"The action of the interaction is executed when the element of the target is pressed with the secondary button. The press is for the innermost node under the pointer: a composite node does not get the presses on its children"

	| element acted |
	element := self eventElementFor: aTLDrawable targeting: aTargetDrawable.
	acted := self actedDrawableFor: aTLDrawable targeting: aTargetDrawable.
	self
		addHandlerOn: BlMouseDownEvent
		to: element
		for: aTargetDrawable
		do: [ :event |
				(event button = BlMouseButton secondary and: [ self event: event isForElement: element ]) ifTrue: [
					self executeAnimatingFrom: (self elementFromTLDrawable: acted) do: [ self executeInteraction: aTLRightClickInteraction forDrawable: acted ] ] ]
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateTLBorderColorLegendEntry: aTLBorderColorLegendEntry [

	^ self legendEntryWith: (TLBlocLegendSwatch borderColor: aTLBorderColorLegendEntry color) label: aTLBorderColorLegendEntry label
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateTLBorderShapeLegendEntry: aTLBorderShapeLegendEntry [
	"The shape is only an outline: it is a border shape"

	^ self legendEntryWith: (TLBlocLegendSwatch shape: aTLBorderShapeLegendEntry styleSheet shape background: Color transparent border: self theme textColor) label: aTLBorderShapeLegendEntry label
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateTLColorLegendEntry: aTLColorLegendEntry [

	^ self legendEntryWith: (TLBlocLegendSwatch color: aTLColorLegendEntry color outline: self theme swatchOutlineColor) label: aTLColorLegendEntry label
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateTLGradientLegendEntry: aTLGradientLegendEntry [

	^ self legendEntryWith: (TLBlocLegendSwatch gradient: aTLGradientLegendEntry gradient outline: self theme swatchOutlineColor) label: aTLGradientLegendEntry label
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateTLHeightLegendEntry: aTLHeightLegendEntry [

	^ self legendEntryWith: (TLBlocLegendSwatch heightArrowColored: self theme iconColor) label: aTLHeightLegendEntry label
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateTLStyleSheetLegendEntry: aTLStyleSheetLegendEntry [
	"A line with the color and the width of the style sheet of a connection"

	| styleSheet |
	styleSheet := aTLStyleSheetLegendEntry styleSheet.
	^ self
		  legendEntryWith: (TLBlocLegendSwatch line: styleSheet color width: ((styleSheet attributes includesKey: #width)
					    ifTrue: [ styleSheet width ]
					    ifFalse: [ 2 ]))
		  label: aTLStyleSheetLegendEntry label
]

{ #category : 'generation-legendEntry' }
TLBlocConnector >> generateTLWidthLegendEntry: aTLWidthLegendEntry [

	^ self legendEntryWith: (TLBlocLegendSwatch widthArrowColored: self theme iconColor) label: aTLWidthLegendEntry label
]

{ #category : 'theme' }
TLBlocConnector >> gridVisible [

	^ gridVisible ifNil: [ self class gridVisible ]
]

{ #category : 'theme' }
TLBlocConnector >> gridVisible: aBoolean [
	"Whether the window shows a grid of dots behind the visualization, which follows its panning and its zoom. Without it, the setting Grid of dots of Telescope Bloc decides (see TLBlocConnector class>>#gridVisible). It is set before the visualization is opened"

	gridVisible := aBoolean
]

{ #category : 'accessing' }
TLBlocConnector >> host: aBlHost [
	"The host of the windows I open, for example BlHeadlessHost default to open them without a display. When nil, the windows use the default host of Bloc"

	host := aBlHost
]

{ #category : 'initialization' }
TLBlocConnector >> initialize [

	super initialize.
	connections := OrderedCollection new.
	placedElements := IdentitySet new.
	pendingStarts := IdentityDictionary new.
	interactionHandlers := IdentityDictionary new.
	generatedInteractions := IdentityDictionary new.
	externalInteractions := IdentityDictionary new.
	layoutReapplied := false.
	animationDuration := 500 milliSeconds
]

{ #category : 'animation' }
TLBlocConnector >> interpolate: aStartAndEnd at: aProgress [
	"The point between the start and the end at the progress of an animation, from 0 to 1. The end itself at the end of the animation, without rounding"

	aProgress >= 1 ifTrue: [ ^ aStartAndEnd value ].
	^ aStartAndEnd key + (aStartAndEnd value - aStartAndEnd key * aProgress)
]

{ #category : 'testing' }
TLBlocConnector >> isTrigger: aTLDrawable [

	^ aTLDrawable class = TLShapeTrigger
]

{ #category : 'updating' }
TLBlocConnector >> keepWatchingTheObstaclesAfterTheNextLayout [

	view whenLayoutedDoOnce: [
			| current |
			current := self obstacleRectangles.
			current = connectionObstacles
				ifTrue: [ stableLayoutCount := stableLayoutCount + 1 ]
				ifFalse: [
						connectionObstacles := current.
						stableLayoutCount := 0.
						self updateConnectionRoutes ].
			stableLayoutCount < self layoutsToBeStable
				ifTrue: [ self keepWatchingTheObstaclesAfterTheNextLayout ]
				ifFalse: [ connectionObstacles := nil ] ]
]

{ #category : 'generation - node' }
TLBlocConnector >> labelElementOf: aNode [
	"The label of the node, or nil when its style gives none"

	^ self labelElementOf: aNode styleSheet: aNode effectiveStyleSheet
]

{ #category : 'generation - node' }
TLBlocConnector >> labelElementOf: aNode styleSheet: styleSheet [
	"The label of the node, made from its effective style sheet, or nil when its style gives none: Telescope says so with the class TLNoNodeLabel, which is not a text to draw"

	^ ((styleSheet attributes includesKey: #nodeLabel) and: [ (styleSheet obtainValue: #nodeLabel forEntity: aNode entity inNode: aNode) ~~ TLNoNodeLabel ]) ifTrue: [
		  TLBlocLabelElement forNode: aNode styleSheet: styleSheet halo: self labelHalo ]
]

{ #category : 'accessing' }
TLBlocConnector >> labelHalo [

	^ labelHalo ifNil: [ self class labelHalo ]
]

{ #category : 'accessing' }
TLBlocConnector >> labelHalo: aBoolean [
	"Whether the labels have a halo, an outline of their letters in the opposite of the color of their text (see TLBlocConnector class>>#labelHalo, which also explains why it is slow). Without it, the setting Halo around the labels of Telescope Bloc decides. It is set before the visualization is opened"

	labelHalo := aBoolean
]

{ #category : 'updating' }
TLBlocConnector >> layoutsToBeStable [
	"The number of layouts in a row where the nodes and their labels did not move, after which the connections stop being watched"

	^ 4
]

{ #category : 'generation - legend' }
TLBlocConnector >> legendEntryWith: aSwatch label: aString [
	"An entry of one row"

	^ TLBlocLegendEntryElement new
		  addRow: aSwatch label: aString;
		  yourself
]

{ #category : 'updating' }
TLBlocConnector >> nodeElementsInTheWayOfConnections [
	"The elements of the nodes which the connections going around the nodes avoid, but not the triggers, which are on the border of their nodes. The view is not searched when no connection goes around the nodes"

	^ (connections anySatisfy: [ :connection | connection avoidsOtherNodes ])
		  ifTrue: [ view allChildrenBreadthFirstSelect: [ :element | element class == TLBlocNodeElement and: [ element isTrigger not ] ] ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'accessing' }
TLBlocConnector >> nodesShapesAvailableForConnector [
	"The shapes a node can have: all but the ones that are only for connections"

	^ TLSimpleShape allSubclasses select: [ :each | each isAvailableForBlocNode ]
]

{ #category : 'updating' }
TLBlocConnector >> obstacleRectangles [
	"The rectangles of the nodes and of their labels, in the coordinates of the content of the view, the ones of the connections, which the connections with segments go around"

	^ (view allChildrenBreadthFirstSelect: [ :element | element class == TLBlocNodeElement and: [ element isTrigger not ] ]) collect: [ :element | element rectangleWithLabelRelativeTo: view content ]
]

{ #category : 'opening' }
TLBlocConnector >> open: aTLVisualization inWindowSized: aDimension titled: aString [

	aTLVisualization generateWith: self.
	self openInWindow: self view named: aString extent: aDimension
]

{ #category : 'opening' }
TLBlocConnector >> openInWindow: anElement named: aTitleString extent: aPoint [
	"Open a given element in a window of a provided extent and specified title"

	| aSpace |
	aSpace := BlSpace new
		          extent: aPoint;
		          title: aTitleString.
	host ifNotNil: [ aSpace host: host ].
	aSpace root background: self theme canvasColor.
	aSpace root addChild: anElement.
	aSpace show
]

{ #category : 'updating' }
TLBlocConnector >> pairOf: aConnectionElement [
	"The two nodes of the connection, in an order which does not depend on its direction"

	^ aConnectionElement fromNode identityHash <= aConnectionElement toNode identityHash
		  ifTrue: [ aConnectionElement fromNode -> aConnectionElement toNode ]
		  ifFalse: [ aConnectionElement toNode -> aConnectionElement fromNode ]
]

{ #category : 'updating' }
TLBlocConnector >> parallelConnectionsSpacing [
	"The distance in pixels between the control points of two connections which are next to each other: the curves are half of it apart"

	^ 40
]

{ #category : 'animation' }
TLBlocConnector >> pendingSizes [
	"The dimension of the composite nodes which an update expands or collapses, before the update: #startPendingAnimation resizes them progressively"

	^ pendingSizes ifNil: [ pendingSizes := IdentityDictionary new ]
]

{ #category : 'layout' }
TLBlocConnector >> placeElement: anElement correspondingToTrigger: aTLShapeTrigger relativeToDrawable: aTLDrawable [
	"The trigger is a child of the element of the drawable, and its center is on the side of the position of the trigger of the style sheet of the drawable: on the right by default"

	(self elementFromTLDrawable: aTLDrawable) addChild: anElement.
	anElement placeAsTriggerAt: (TLPosition for: aTLDrawable effectiveStyleSheet triggerPosition)
]

{ #category : 'layout' }
TLBlocConnector >> placementsOfPlacedItemsIn: group [
	"Where the items are before a layout moves them: the last place asked for, which is where an animation in progress has put them"

	| placements |
	placements := IdentityDictionary new.
	group do: [ :item | (placedElements includes: item) ifTrue: [ placements at: item put: item placement ] ].
	^ placements
]

{ #category : 'animation' }
TLBlocConnector >> rememberSizeOf: aCompositeElement [
	"The dimension of the composite node before an update fits it to its children or releases them, when it is already shown: a new composite node appears at its size. A composite which an update resizes several times keeps the first one"

	(placedElements includes: aCompositeElement) ifTrue: [ self pendingSizes at: aCompositeElement ifAbsentPut: [ aCompositeElement dimension ] ]
]

{ #category : 'layout' }
TLBlocConnector >> rememberStartsOf: group from: previousPlacements [
	"The place where an item was before the update, or the origin of the animation for a new item, which appears centered on it. An item which a layout moves several times in an update keeps the first one"

	group do: [ :item |
		(previousPlacements at: item ifAbsent: [ animationOrigin ifNotNil: [ :origin | item placementCenteredAt: origin ] ]) ifNotNil: [ :start | pendingStarts at: item ifAbsentPut: [ start ] ] ]
]

{ #category : 'view' }
TLBlocConnector >> removeElementConnectionFromView: element [
	connections remove: element ifAbsent: [  ].
	element fromNode unregisterConnection: element.
	element toNode unregisterConnection: element.
	element removeFromParent
]

{ #category : 'drawing - removing' }
TLBlocConnector >> removeElementFromView: element associatedToDrawable: aTLDrawable [

	element removeFromParent
]

{ #category : 'view' }
TLBlocConnector >> removeElementLegendItemFromView: element [

	self flag: #TODO
]

{ #category : 'view' }
TLBlocConnector >> removeElementnteractionFromView: anElement [

	anElement removeFromParent
]

{ #category : 'removing - group' }
TLBlocConnector >> removeGroup: aTLGroup [
	"The children of a composite node are removed with their group: its node is not as big as them any more"

	| composite |
	(shapeByDrawable includesKey: aTLGroup) ifFalse: [ ^ self ].
	composite := self compositeNodeOfGroup: aTLGroup.
	(self elementFromTLDrawable: aTLGroup) element removeFromParent.
	super removeGroup: aTLGroup.
	composite ifNotNil: [
			self
				elementFromTLDrawable: composite
				ifPresent: [ :compositeElement |
						self rememberSizeOf: compositeElement.
						compositeElement releaseChildren ]
				ifNone: [ ] ]
]

{ #category : 'generation - interaction' }
TLBlocConnector >> removeInteractionHandlersOf: aTLDrawable [

	(interactionHandlers removeKey: aTLDrawable ifAbsent: [ #(  ) ]) do: [ :association |
			association key
				removeEventHandler: association value;
				mouseCursor: nil ].
	externalInteractions removeKey: aTLDrawable ifAbsent: [ ].
	self menuInteractionByDrawable removeKey: aTLDrawable ifAbsent: [ ]
]

{ #category : 'removing - legend' }
TLBlocConnector >> removeLegend: aTLLegend [

	self view removeLegend.
	self unregisterShapeForDrawable: aTLLegend
]

{ #category : 'triggers' }
TLBlocConnector >> removeTriggersOf: aDrawable [
	"The elements of the triggers of a node, which are made again with its interactions"

	self elementFromTLDrawable: aDrawable ifPresent: [ :element | element class = TLBlocNodeElement ifTrue: [ element triggerElements do: #removeFromParent ] ] ifNone: [ ]
]

{ #category : 'updating' }
TLBlocConnector >> routeOutdatedConnections [
	"The connections which do not join their nodes as they are anymore are made again, and the ones which go around the nodes, as a node may be in their way now. The others cannot change, and they are many: they are left alone"

	| nodeElements |
	nodeElements := self nodeElementsInTheWayOfConnections.
	connections do: [ :connection | (connection avoidsOtherNodes or: [ connection isJoiningTheNodesWhereTheyAre not ]) ifTrue: [ self updateRouteOf: connection among: nodeElements ] ]
]

{ #category : 'layout' }
TLBlocConnector >> settleAnimation [
	"A layout starts while an animation is in progress: the items go to the place and the size the animation was bringing them to, and where they were and their size are remembered"

	animation ifNil: [ ^ self ].
	animation stop.
	animation := nil.
	runningMoves keysAndValuesDo: [ :item :move |
			pendingStarts at: item ifAbsentPut: [ item placement ].
			item placeAt: move value ].
	runningMoves := nil.
	runningResizes ifNotNil: [ :resizes |
			resizes keysAndValuesDo: [ :element :resize |
					self pendingSizes at: element ifAbsentPut: [ element dimension ].
					element resizeTo: resize value ] ].
	runningResizes := nil
]

{ #category : 'generation - interaction' }
TLBlocConnector >> showPopUpOf: aPopUpAction for: aTLDrawable [
	"The text of the action for the entity of the drawable, near the element of the drawable, at the position of the action"

	TLBlocPopUpElement
		showText: (aPopUpAction obtain: aPopUpAction textBlock on: aTLDrawable entity) asString
		near: (self elementFromTLDrawable: aTLDrawable)
		position: (aPopUpAction obtainsPositionFrom: aTLDrawable)
		theme: self theme
]

{ #category : 'updating' }
TLBlocConnector >> spreadParallelConnections [
	"The connections between the same two nodes, in any direction, are told their offset: a connection alone has none and the others are spread on both sides of the line between the nodes. The sign follows the direction of the connection, to the left of it when it is positive, so that two connections in opposite directions are not on the same side"

	| groups |
	groups := Dictionary new.
	connections do: [ :connection | (groups at: (self pairOf: connection) ifAbsentPut: [ OrderedCollection new ]) add: connection ].
	groups keysAndValuesDo: [ :pair :group |
			group doWithIndex: [ :connection :index |
					| offset |
					offset := group size = 1
						          ifTrue: [ 0 ]
						          ifFalse: [ index - (group size + 1 / 2) * self parallelConnectionsSpacing ].
					connection parallelOffset: (connection fromNode == pair key
							 ifTrue: [ offset ]
							 ifFalse: [ offset negated ]) ] ]
]

{ #category : 'accessing' }
TLBlocConnector >> stableLayoutCount [
	^ stableLayoutCount
]

{ #category : 'layout' }
TLBlocConnector >> startPendingAnimation [
	"The update is done and the items are at their final place and size. They go back to where they were, and an animation brings them to their place, slowly at first and at the end, with the connections following them. The new items start from the origin of the animation, if there is one. The places are the top left corners of the elements, so that the nodes of a group, which move with it, do not change where the group goes. The composite nodes which were expanded or collapsed go back to their previous dimension too, and grow or shrink to the new one during the same animation"

	| moves resizes transition |
	moves := IdentityDictionary new.
	pendingStarts keysAndValuesDo: [ :item :start |
			| target |
			target := item placement.
			target = start ifFalse: [ moves at: item put: start -> target ] ].
	pendingStarts := IdentityDictionary new.
	resizes := IdentityDictionary new.
	self pendingSizes keysAndValuesDo: [ :element :start | element dimension = start ifFalse: [ resizes at: element put: start -> element dimension ] ].
	pendingSizes := IdentityDictionary new.
	((moves isEmpty and: [ resizes isEmpty ]) or: [ animationDuration isZero ]) ifTrue: [ ^ self ].
	moves keysAndValuesDo: [ :item :move | item placeAt: move key ].
	resizes keysAndValuesDo: [ :element :resize | element resizeTo: resize key ].
	runningMoves := moves.
	runningResizes := resizes.
	transition := BlNumberTransition new
		              from: 0;
		              to: 1;
		              duration: animationDuration;
		              easing: TLBlocSmoothEasing new;
		              onStepDo: [ :progress |
				              moves keysAndValuesDo: [ :item :move | item placeAt: (self interpolate: move at: progress) ].
				              resizes keysAndValuesDo: [ :element :resize | element resizeTo: (self interpolate: resize at: progress) ].
				              self updateConnections ];
		              yourself.
	transition onFinishedDo: [ animation == transition ifTrue: [ self forgetAnimation ] ].
	animation := transition.
	view addAnimation: transition
]

{ #category : 'theme' }
TLBlocConnector >> theme [
	"The theme which gives my colors: the default one unless I was given another one"

	^ theme ifNil: [ theme := TLBlocTheme default ]
]

{ #category : 'theme' }
TLBlocConnector >> theme: aTheme [
	"The theme of the window, of the toolbar, of the legend, of the menus and of the pop ups (see TLBlocTheme). It is given to the elements when they are made: it is set before the visualization is opened"

	theme := aTheme
]

{ #category : 'generation - interaction' }
TLBlocConnector >> togglePopUpOf: aPopUpAction for: aTLDrawable [

	| element |
	element := self elementFromTLDrawable: aTLDrawable.
	(TLBlocPopUpElement shownIn: element space root)
		ifNil: [ self showPopUpOf: aPopUpAction for: aTLDrawable ]
		ifNotNil: [ :popUp |
				popUp owner == element
					ifTrue: [ popUp removeFromParent ]
					ifFalse: [ self showPopUpOf: aPopUpAction for: aTLDrawable ] ]
]

{ #category : 'generation - interaction' }
TLBlocConnector >> triggerExternal: anInteractionOrItsId [
	"Executes the action of the external trigger interactions, given or found by their id, on all the drawables they are for. The visualization is updated once, after all the actions. Something outside of the visualization, such as a button of the application, calls it"

	| id groups visualization |
	id := anInteractionOrItsId isString
		      ifTrue: [ anInteractionOrItsId ]
		      ifFalse: [ anInteractionOrItsId triggerId ].
	groups := IdentityDictionary new.
	externalInteractions keysAndValuesDo: [ :drawable :interactions |
		interactions do: [ :interaction | interaction triggerId = id ifTrue: [ (groups at: interaction ifAbsentPut: [ OrderedCollection new ]) add: drawable ] ] ].
	groups ifEmpty: [ ^ self ].
	groups keysAndValuesDo: [ :interaction :drawables |
			visualization := drawables first visualization.
			drawables do: [ :drawable | interaction actionOn: drawable ] ].
	visualization update
]

{ #category : 'updating - shape' }
TLBlocConnector >> update: shape withCompositeLabelShape: aTLCompositeLabelShape [
	self shouldBeImplemented
]

{ #category : 'updating - shape' }
TLBlocConnector >> update: shape withEllipseShape: aTLEllipseShape [
	self shouldBeImplemented
]

{ #category : 'updating - shape' }
TLBlocConnector >> update: shape withLabelShape: aTLLabelShape [
	self shouldBeImplemented
]

{ #category : 'updating - shape' }
TLBlocConnector >> update: shape withRectangleShape: aTLRectangleShape [
	self shouldBeImplemented
]

{ #category : 'updating' }
TLBlocConnector >> updateConnectionRoutes [
	"Those which join the same two nodes are spread first, so that a Bezier curve is an arc for them. Then only the connections which do not join their nodes as they are anymore are made again, and the ones which go around the nodes (see #routeOutdatedConnections): an update, such as the highlight of a mouse over, does not move most of them, and routing 2000 connections takes more than 100 ms"

	self spreadParallelConnections.
	self routeOutdatedConnections
]

{ #category : 'updating' }
TLBlocConnector >> updateConnections [
	"The connections join the borders of their nodes, which the layouts have just placed. The connections which go around the nodes are made again while the nodes and their labels move, because the labels are measured and placed after the layouts and are in their way too"

	self updateConnectionRoutes.
	self watchTheObstaclesOfTheConnections
]

{ #category : 'updating - connection' }
TLBlocConnector >> updateEdgeOf: aConnection [
	"An interaction changed the style of the connection, for example to highlight it: the element is made again from the style sheet, and the connections are drawn again once the update is done"

	(self elementFromTLDrawable: aConnection) customizeFromConnection: aConnection.
	self easeColorsOf: (self elementFromTLDrawable: aConnection)
]

{ #category : 'updating - node' }
TLBlocConnector >> updateElementNodeOf: aNode [
	"An interaction changed the style or the entity of the node, for example to highlight it or to move it: the element is made again from the style sheet, and its label follows the entity. The style of its triggers may depend on it too"

	| element |
	element := self elementFromTLDrawable: aNode.
	element customizeFromNode: aNode.
	self easeColorsOf: element.
	element replaceLabelWith: (self labelElementOf: aNode).
	self updateTriggersOf: aNode
]

{ #category : 'updating - interaction' }
TLBlocConnector >> updateInteractionsOf: aDrawable [
	"The interactions of a drawable are made again when they are not the ones the handlers were made for, for example when a node moved to another group: the triggers of the node are made again too. An update which does not change them, such as a highlight, leaves the handlers as they are"

	| generated |
	generated := generatedInteractions at: aDrawable ifAbsent: [ ^ self ].
	generated = aDrawable allInteractions asArray ifTrue: [ ^ self ].
	self removeInteractionHandlersOf: aDrawable.
	self removeTriggersOf: aDrawable.
	self generateInteractionsOf: aDrawable targetingDrawable: aDrawable
]

{ #category : 'updating - legend' }
TLBlocConnector >> updateLegend: aTLLegend [
	"The legend is made again when something asked for it, for example when the entries changed: it depends on the nodes, which an update may have changed. The element of the previous legend is not removed first: the view keeps it and gives it the new entries, so that the legend does not jump to the top of the window while a new element waits for its layout"

	aTLLegend isUpdateRequired ifFalse: [ ^ self ].
	self unregisterShapeForDrawable: aTLLegend.
	self generateLegend: aTLLegend.
	aTLLegend updateDone
]

{ #category : 'updating' }
TLBlocConnector >> updateOutdatedConnections [
	"The user moved a node, and its children with it, but a node can also move without the user touching it, for example a composite node which fits its children once a label is measured: the connections which do not join their nodes as they are anymore are made again (see #routeOutdatedConnections). A drag asks for it at each move of the mouse. No connection was added or removed: the parallel ones are not spread again"

	self routeOutdatedConnections.
	self watchTheObstaclesOfTheConnections
]

{ #category : 'updating' }
TLBlocConnector >> updateRouteOf: aConnection among: someNodeElements [
	"Only the connections which go around the nodes look at the rectangles of the other nodes"

	aConnection updateAvoiding: (aConnection avoidsOtherNodes
			 ifTrue: [ aConnection obstaclesAmong: someNodeElements ]
			 ifFalse: [ #(  ) ])
]

{ #category : 'updating - interaction' }
TLBlocConnector >> updateShapeTrigger: aTLShapeTrigger [
	"The style of a trigger changed, for example because its node was expanded: its element is made again from the style, and its label too"

	| element |
	element := self elementFromTLDrawable: aTLShapeTrigger.
	element customizeFromNode: aTLShapeTrigger.
	element replaceLabelWith: (self labelElementOf: aTLShapeTrigger)
]

{ #category : 'triggers' }
TLBlocConnector >> updateTriggersOf: aNode [
	"The style of a trigger may depend on its node, which has just changed: the triggers of the node are made again from their style"

	triggerForInteractionAndDrawable keysAndValuesDo: [ :interactionAndDrawable :trigger | interactionAndDrawable value == aNode ifTrue: [ self updateShapeTrigger: trigger ] ]
]

{ #category : 'view' }
TLBlocConnector >> updateViewForVisualization: aTLVisualization [
	"The elements are updated one by one, and the layouts have put them at their final place. The visualization is fitted into its window if a layout was applied again and the auto fit is on, then the items which moved are animated, and the connections have to join the nodes again: some were added or removed, and the nodes have moved"

	| reapplied |
	reapplied := layoutReapplied and: [ view autoFitOnLayout ].
	layoutReapplied := false.
	reapplied ifTrue: [ view fitIntoWindow ].
	self startPendingAnimation.
	reapplied ifTrue: [ self fitAgainWhenTheNodesAreMeasured ].
	self updateConnections
]

{ #category : 'updating' }
TLBlocConnector >> watchTheObstaclesOfTheConnections [
	"The labels are measured and placed after the layouts: the connections which go around the nodes are made again after each layout which moves a node or a label, until nothing has moved for a few layouts"

	| watching |
	(connections anySatisfy: [ :connection | connection avoidsOtherNodes ]) ifFalse: [ ^ self ].
	watching := connectionObstacles isNotNil.
	connectionObstacles := self obstacleRectangles.
	stableLayoutCount := 0.
	watching ifFalse: [ self keepWatchingTheObstaclesAfterTheNextLayout ]
]
