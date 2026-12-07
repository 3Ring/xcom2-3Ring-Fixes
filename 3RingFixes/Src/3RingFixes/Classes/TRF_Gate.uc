class TRF_Gate extends Object config(ThreeRingFixes);

`include(3RingFixes\Classes\3RingFixesDbg.uci)

`if(`isdefined(debug))
// debug-log dedup state only: the last values logged, so a per-click line repeats only when its value changes
var config float DbgLastK, DbgLastWidth;
var config bool DbgNoCursor, DbgNoMovie;
`endif

// The native TestHitPointToFlash reads its point as if the movie were 1920 UI units wide (vanilla passes m_v2MouseLoc unmapped),
// so on a wide movie (m_v2ScaledDimension.X > 1920) the point is shrunk about the UI centre by 1920 / ScaledDimension.X; identity at 16:9 and narrower.
static function Vector2D MapPoint(Vector2D P, UIMovie M)
{
	local Vector2D R;
	local float K;

	K = 1920.0 / M.m_v2ScaledDimension.X;
`if(`isdefined(debug))
	if (K != default.DbgLastK || M.m_v2ScaledDimension.X != default.DbgLastWidth)
	{
		default.DbgLastK = K;
		default.DbgLastWidth = M.m_v2ScaledDimension.X;
		`TRFDbg("Click fix: gate scale factor K=" $ K $ " (movie width " $ M.m_v2ScaledDimension.X $ ") for point " $ P.X $ "/" $ P.Y);
	}
`endif
	R.X = 960.0 + (P.X - 960.0) * K;
	R.Y = 540.0 + (P.Y - 540.0) * K;
	return R;
}

// The input classes' TestMouseConsumedByFlash with the fix on: vanilla's per-frame cache around Consumed.
static function bool Cached(XComInputBase In)
{
	if (!In.m_bConsumedByFlashCached)
	{
		In.m_bConsumedByFlash = Consumed(In);
		In.m_bConsumedByFlashCached = true;
	}
	return In.m_bConsumedByFlash;
}

// TestMouseConsumedHelper(Get2DMovie()) with the mapped point; the helper is private so it is reproduced here.
static function bool Consumed(XComInputBase In)
{
	local Vector2D Pos;
	local UIMovie Movie;

	if (XComPlayerController(In.Outer).Pres.m_kUIMouseCursor != none)
		Pos = XComPlayerController(In.Outer).Pres.m_kUIMouseCursor.m_v2MouseLoc;
`if(`isdefined(debug))
	if ((XComPlayerController(In.Outer).Pres.m_kUIMouseCursor == none) != default.DbgNoCursor)
	{
		default.DbgNoCursor = !default.DbgNoCursor;
		if (default.DbgNoCursor)
			`TRFDbg("Click fix: no UI mouse cursor so the point stays 0/0");
	}
`endif
	Movie = In.Get2DMovie();
`if(`isdefined(debug))
	if ((Movie == none) != default.DbgNoMovie)
	{
		default.DbgNoMovie = !default.DbgNoMovie;
		if (default.DbgNoMovie)
			`TRFDbg("Click fix: no 2D movie so the click is not consumed");
	}
`endif
	return Movie != none && In.TestHitPointToFlash(MapPoint(Pos, Movie), Movie);
}
