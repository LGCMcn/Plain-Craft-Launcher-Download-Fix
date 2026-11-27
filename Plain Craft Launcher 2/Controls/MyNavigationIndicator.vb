Imports System.Windows.Media.Animation
Imports System.Windows.Threading

'在主窗口的合成通道绘制胶囊和文字，不在切页时交接绘制权。
Public Class MyNavigationIndicator
    Inherits FrameworkElement
    Private ReadOnly Pill As New DrawingVisual()
    Private ReadOnly Label As New DrawingVisual()
    Private ReadOnly Shift As New TranslateTransform()
    Private ReadOnly Stretch As New ScaleTransform(1, 1)
    Private TargetX As Double, TargetWidth As Double
    Private Ink As DrawingGroup
    Private InkKey As String
    Private InkRetry As DispatcherOperation
    Private InkAttempts As Integer
    Private Glide As DoubleAnimation
    Friend ReadOnly Property HasSelectionInk As Boolean
        Get
            Return Ink IsNot Nothing
        End Get
    End Property

    Public Sub New()
        IsHitTestVisible = False
        SnapsToDevicePixels = False : UseLayoutRounding = False
        Dim Transform As New TransformGroup()
        Transform.Children.Add(Stretch) : Transform.Children.Add(Shift)
        Pill.Transform = Transform
        Label.Clip = New RectangleGeometry(New Rect(0, 0, 78, 27), 13.5, 13.5) With {.Transform = Transform}
        Using Context = Pill.RenderOpen()
            Context.DrawRoundedRectangle(Brushes.White, Nothing, New Rect(0, 0, 78, 27), 13.5, 13.5)
        End Using
        Pill.Opacity = 0
        AddVisualChild(Pill) : AddVisualChild(Label)
    End Sub
    Protected Overrides ReadOnly Property VisualChildrenCount As Integer
        Get
            Return 2
        End Get
    End Property
    Protected Overrides Function GetVisualChild(Index As Integer) As Visual
        Select Case Index
            Case 0 : Return Pill
            Case 1 : Return Label
            Case Else : Throw New ArgumentOutOfRangeException(NameOf(Index))
        End Select
    End Function
    Private Sub StopMotion() Handles Me.Unloaded
        ClearAnimation()
        If InkRetry?.Status = DispatcherOperationStatus.Pending Then InkRetry.Abort()
        InkRetry = Nothing : InkAttempts = 0
    End Sub
    Public Sub SelectTarget(X As Double, Width As Double, Animate As Boolean)
        If Double.IsNaN(X) OrElse Double.IsInfinity(X) OrElse Width <= 0 OrElse Double.IsNaN(Width) OrElse Double.IsInfinity(Width) Then Return
        Dim AnimateMotion = NavigationMotionEnabled()
        If Math.Abs(TargetX - X) < 0.001 AndAlso Math.Abs(TargetWidth - Width) < 0.001 AndAlso AnimateMotion Then Return
        Dim OldX = Shift.X, OldScale = Stretch.ScaleX, WasVisible = TargetWidth > 0
        ClearAnimation()
        TargetX = X : TargetWidth = Width
        Shift.X = X : Stretch.ScaleX = Width / 78
        Pill.Opacity = 1
        If Not IsLoaded OrElse Not Animate OrElse Not AnimateMotion OrElse Not WasVisible Then Return
        '从当前可见位置续接，快速点击不会先跳到上一个目标。
        Dim Duration = TimeSpan.FromMilliseconds(130)
        Dim Ease As New QuadraticEase With {.EasingMode = EasingMode.EaseOut}
        Dim Travel = X - OldX
        '首帧已经有少量位移，避免时钟的零进度帧看起来像点击未响应。
        Dim FirstX = OldX + Math.Sign(Travel) * Math.Min(6, Math.Abs(Travel) * 0.08)
        Glide = New DoubleAnimation(FirstX, X, Duration) With {.EasingFunction = Ease, .FillBehavior = FillBehavior.Stop}
        Dim Resize As New DoubleAnimation(OldScale, Width / 78, Duration) With {.EasingFunction = Ease, .FillBehavior = FillBehavior.Stop}
        AddHandler Glide.Completed, AddressOf MotionCompleted
        Shift.BeginAnimation(TranslateTransform.XProperty, Glide)
        Stretch.BeginAnimation(ScaleTransform.ScaleXProperty, Resize)
    End Sub
    Private Sub MotionCompleted(Sender As Object, Args As EventArgs)
        ClearAnimation()
    End Sub
    Private Sub ClearAnimation()
        If Glide Is Nothing Then Return
        RemoveHandler Glide.Completed, AddressOf MotionCompleted
        Glide = Nothing
        Shift.BeginAnimation(TranslateTransform.XProperty, Nothing)
        Stretch.BeginAnimation(ScaleTransform.ScaleXProperty, Nothing)
    End Sub

    Friend Sub UpdateInk(CoordinateSpace As FrameworkElement, Selector As StackPanel)
        Dim Elements As New List(Of FrameworkElement)
        For Each Button In Selector.Children.OfType(Of MyRadioButton)().Where(Function(Value) Value.Visibility = Visibility.Visible)
            Elements.Add(Button.ShapeLogo) : Elements.Add(Button.LabText)
        Next
        Dim Brush = TryCast(CoordinateSpace.TryFindResource("ColorBrush3"), Brush)
        If Brush Is Nothing Then Brush = Brushes.DodgerBlue
        Brush = Brush.CloneCurrentValue() : Brush.Freeze()
        Dim Key = Brush.ToString() & String.Join("|", Elements.Select(Function(Item) Item.TranslatePoint(New Point(), CoordinateSpace).ToString() & ":" & Item.RenderSize.ToString() & If(TypeOf Item Is TextBlock, ":" & CType(Item, TextBlock).FontFamily.ToString() & ":" & CType(Item, TextBlock).Text, "")))
        If Key = InkKey Then Return
        Dim Drawing As New DrawingGroup()
        For Each Element In Elements
            Dim Content = VisualTreeHelper.GetDrawing(Element)
            If Content Is Nothing Then
                If InkAttempts < 3 AndAlso (InkRetry Is Nothing OrElse InkRetry.Status <> DispatcherOperationStatus.Pending) Then
                    InkAttempts += 1
                    InkRetry = Dispatcher.BeginInvoke(DispatcherPriority.ContextIdle, New Action(
                        Sub()
                            InkRetry = Nothing
                            If IsLoaded Then UpdateInk(CoordinateSpace, Selector)
                        End Sub))
                End If
                Return
            End If
            Dim Copy = Content.CloneCurrentValue()
            Recolor(Copy, Brush)
            Dim Mapping = Element.TransformToAncestor(CoordinateSpace)
            Dim Origin = Mapping.Transform(New Point()), X = Mapping.Transform(New Point(1, 0)), Y = Mapping.Transform(New Point(0, 1))
            Dim Transform As New TransformGroup()
            If Copy.Transform IsNot Nothing Then Transform.Children.Add(Copy.Transform)
            Transform.Children.Add(New MatrixTransform(New Matrix(X.X - Origin.X, X.Y - Origin.Y, Y.X - Origin.X, Y.Y - Origin.Y, Origin.X, Origin.Y)))
            Copy.Transform = Transform : Drawing.Children.Add(Copy)
        Next
        Drawing.Freeze() : Ink = Drawing : InkKey = Key : InkAttempts = 0
        DrawLocalInk()
    End Sub

    Private Sub DrawLocalInk()
        Using Context = Label.RenderOpen()
            If Ink IsNot Nothing Then Context.DrawDrawing(Ink)
        End Using
    End Sub

    Private Shared Sub Recolor(Drawing As Drawing, Brush As Brush)
        If TypeOf Drawing Is DrawingGroup Then
            For Each Child In CType(Drawing, DrawingGroup).Children
                Recolor(Child, Brush)
            Next
        ElseIf TypeOf Drawing Is GeometryDrawing Then
            CType(Drawing, GeometryDrawing).Brush = Brush
        ElseIf TypeOf Drawing Is GlyphRunDrawing Then
            CType(Drawing, GlyphRunDrawing).ForegroundBrush = Brush
        End If
    End Sub

    Friend Function ReadMotionStateAsync() As Task(Of Double())
        Return Task.FromResult({Shift.X, Stretch.ScaleX * 78, If(Glide IsNot Nothing, 1.0, 0.0)})
    End Function
End Class
