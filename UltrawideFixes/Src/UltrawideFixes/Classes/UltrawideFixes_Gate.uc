class UltrawideFixes_Gate extends Object config(UltrawideFixes);

var config bool bFixGate;

// The native TestHitPointToFlash reads its point as if the movie were 1920 UI units wide (XComInputBase.uc:203-216 passes m_v2MouseLoc unmapped),
// so on a wide movie (m_v2ScaledDimension.X > 1920) the point is shrunk about the UI centre by 1920 / ScaledDimension.X; identity at 16:9 and narrower.
static function Vector2D MapPoint(Vector2D P, UIMovie M)
{
	local Vector2D R;
	local float K;

	K = 1920.0 / M.m_v2ScaledDimension.X;
	R.X = 960.0 + (P.X - 960.0) * K;
	R.Y = 540.0 + (P.Y - 540.0) * K;
	return R;
}

// TestMouseConsumedHelper(Get2DMovie()) with the mapped point; the helper is private so it is reproduced here.
static function bool Consumed(XComInputBase In)
{
	local Vector2D Pos;
	local UIMovie Movie;

	if (XComPlayerController(In.Outer).Pres.m_kUIMouseCursor != none)
		Pos = XComPlayerController(In.Outer).Pres.m_kUIMouseCursor.m_v2MouseLoc;
	Movie = In.Get2DMovie();
	return Movie != none && In.TestHitPointToFlash(MapPoint(Pos, Movie), Movie);
}
