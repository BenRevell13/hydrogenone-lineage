#!/usr/bin/env python3
"""Adapt RED's CloudmindsLauncher (Pie, bundled SystemUI shared lib) to Android 11.

Run on the smali tree from `apktool d -r`. Each replacement must match exactly once.
Only the bundled com.android.systemui.shared wrappers are changed: they call
framework internals whose signatures changed between Pie and Android 11.
"""
import sys, os
root = sys.argv[1]
SH = os.path.join(root, 'com/android/systemui/shared')

def patch(rel, old, new):
    p = os.path.join(SH, rel)
    s = open(p).read()
    n = s.count(old)
    if n != 1:
        sys.exit(f'{rel}: expected 1 match, found {n}:\n{old}')
    open(p, 'w').write(s.replace(old, new))
    print('patched', rel)

# IActivityManager.getFilteredTasks(III) -> IActivityTaskManager.getFilteredTasks(IZ)
patch('system/ActivityManagerWrapper.smali',
'''    invoke-static {}, Landroid/app/ActivityManager;->getService()Landroid/app/IActivityManager;

    move-result-object v1

    const/4 v2, 0x1

    const/4 v3, 0x2

    invoke-interface {v1, v2, p1, v3}, Landroid/app/IActivityManager;->getFilteredTasks(III)Ljava/util/List;''',
'''    invoke-static {}, Landroid/app/ActivityTaskManager;->getService()Landroid/app/IActivityTaskManager;

    move-result-object v1

    const/4 v2, 0x1

    const/4 v3, 0x0

    invoke-interface {v1, v2, v3}, Landroid/app/IActivityTaskManager;->getFilteredTasks(IZ)Ljava/util/List;''')

# IWindowManager methods gained a displayId argument (default display = 0)
patch('system/WindowManagerWrapper.smali',
'''    invoke-interface {v0}, Landroid/view/IWindowManager;->getNavBarPosition()I''',
'''    const/4 v1, 0x0

    invoke-interface {v0, v1}, Landroid/view/IWindowManager;->getNavBarPosition(I)I''')
patch('system/WindowManagerWrapper.smali',
'''    invoke-interface {v0, v1, v2, p4}, Landroid/view/IWindowManager;->overridePendingAppTransitionMultiThumbFuture(Landroid/view/IAppTransitionAnimationSpecsFuture;Landroid/os/IRemoteCallback;Z)V''',
'''    const/4 p3, 0x0

    invoke-interface {v0, v1, v2, p4, p3}, Landroid/view/IWindowManager;->overridePendingAppTransitionMultiThumbFuture(Landroid/view/IAppTransitionAnimationSpecsFuture;Landroid/os/IRemoteCallback;ZI)V''')
patch('system/InputConsumerController.smali',
'''    iget-object v2, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mName:Ljava/lang/String;

    invoke-interface {v1, v2}, Landroid/view/IWindowManager;->destroyInputConsumer(Ljava/lang/String;)Z

    .line 150
    iget-object v1, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mWindowManager:Landroid/view/IWindowManager;

    iget-object v2, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mToken:Landroid/os/IBinder;

    iget-object v3, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mName:Ljava/lang/String;

    invoke-interface {v1, v2, v3, v0}, Landroid/view/IWindowManager;->createInputConsumer(Landroid/os/IBinder;Ljava/lang/String;Landroid/view/InputChannel;)V''',
'''    iget-object v2, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mName:Ljava/lang/String;

    const/4 v3, 0x0

    invoke-interface {v1, v2, v3}, Landroid/view/IWindowManager;->destroyInputConsumer(Ljava/lang/String;I)Z

    .line 150
    iget-object v1, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mWindowManager:Landroid/view/IWindowManager;

    iget-object v2, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mToken:Landroid/os/IBinder;

    iget-object v3, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mName:Ljava/lang/String;

    const/4 v4, 0x0

    invoke-interface {v1, v2, v3, v4, v0}, Landroid/view/IWindowManager;->createInputConsumer(Landroid/os/IBinder;Ljava/lang/String;ILandroid/view/InputChannel;)V''')
patch('system/InputConsumerController.smali',
'''    iget-object v1, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mName:Ljava/lang/String;

    invoke-interface {v0, v1}, Landroid/view/IWindowManager;->destroyInputConsumer(Ljava/lang/String;)Z''',
'''    iget-object v1, p0, Lcom/android/systemui/shared/system/InputConsumerController;->mName:Ljava/lang/String;

    const/4 v2, 0x0

    invoke-interface {v0, v1, v2}, Landroid/view/IWindowManager;->destroyInputConsumer(Ljava/lang/String;I)Z''')

# IRecentsAnimationController: finish(Z) -> finish(ZZ); setSplitScreenMinimized removed
patch('system/RecentsAnimationControllerCompat.smali',
'''    invoke-interface {v0, p1}, Landroid/view/IRecentsAnimationController;->finish(Z)V''',
'''    const/4 v1, 0x0

    invoke-interface {v0, p1, v1}, Landroid/view/IRecentsAnimationController;->finish(ZZ)V''')
patch('system/RecentsAnimationControllerCompat.smali',
'''    invoke-interface {v0, p1}, Landroid/view/IRecentsAnimationController;->setSplitScreenMinimized(Z)V''',
'''    nop''')

# TaskSnapshot: hardware bitmap wrap, isReducedResolution -> isLowResolution, getScale removed
patch('recents/model/ThumbnailData.smali',
'''    invoke-static {v0}, Landroid/graphics/Bitmap;->createHardwareBitmap(Landroid/graphics/GraphicBuffer;)Landroid/graphics/Bitmap;''',
'''    invoke-virtual {p1}, Landroid/app/ActivityManager$TaskSnapshot;->getColorSpace()Landroid/graphics/ColorSpace;

    move-result-object v1

    invoke-static {v0, v1}, Landroid/graphics/Bitmap;->wrapHardwareBuffer(Landroid/graphics/GraphicBuffer;Landroid/graphics/ColorSpace;)Landroid/graphics/Bitmap;''')
patch('recents/model/ThumbnailData.smali',
'''    invoke-virtual {p1}, Landroid/app/ActivityManager$TaskSnapshot;->isReducedResolution()Z''',
'''    invoke-virtual {p1}, Landroid/app/ActivityManager$TaskSnapshot;->isLowResolution()Z''')
patch('recents/model/ThumbnailData.smali',
'''    invoke-virtual {p1}, Landroid/app/ActivityManager$TaskSnapshot;->getScale()F

    move-result v0''',
'''    const/high16 v0, 0x3f800000    # 1.0f''')

# android.view.RenderNode/ThreadedRenderer -> android.graphics.RenderNode/HardwareRenderer
patch('recents/view/RecentsTransition.smali',
'''    invoke-static {v0, v1}, Landroid/view/RenderNode;->create(Ljava/lang/String;Landroid/view/View;)Landroid/view/RenderNode;''',
'''    invoke-static {v0, v1}, Landroid/graphics/RenderNode;->create(Ljava/lang/String;Landroid/graphics/RenderNode$AnimationHost;)Landroid/graphics/RenderNode;''')
patch('recents/view/RecentsTransition.smali',
'''    invoke-virtual {v0, v1, v1, p0, p1}, Landroid/view/RenderNode;->setLeftTopRightBottom(IIII)Z''',
'''    invoke-virtual {v0, v1, v1, p0, p1}, Landroid/graphics/RenderNode;->setLeftTopRightBottom(IIII)Z''')
patch('recents/view/RecentsTransition.smali',
'''    invoke-virtual {v0, v1}, Landroid/view/RenderNode;->setClipToBounds(Z)Z''',
'''    invoke-virtual {v0, v1}, Landroid/graphics/RenderNode;->setClipToBounds(Z)Z''')
patch('recents/view/RecentsTransition.smali',
'''    invoke-virtual {v0, p0, p1}, Landroid/view/RenderNode;->start(II)Landroid/view/DisplayListCanvas;''',
'''    invoke-virtual {v0, p0, p1}, Landroid/graphics/RenderNode;->beginRecording(II)Landroid/graphics/RecordingCanvas;''')
patch('recents/view/RecentsTransition.smali',
'''    invoke-virtual {v0, v1}, Landroid/view/RenderNode;->end(Landroid/view/DisplayListCanvas;)V''',
'''    invoke-virtual {v0}, Landroid/graphics/RenderNode;->endRecording()V''')
patch('recents/view/RecentsTransition.smali',
'''    invoke-static {v0, p0, p1}, Landroid/view/ThreadedRenderer;->createHardwareBitmap(Landroid/view/RenderNode;II)Landroid/graphics/Bitmap;''',
'''    invoke-static {v0, p0, p1}, Landroid/graphics/HardwareRenderer;->createHardwareBitmap(Landroid/graphics/RenderNode;II)Landroid/graphics/Bitmap;''')
# createInputConsumer now needs a 5th register (displayId)
patch('system/InputConsumerController.smali',
'''.method public registerInputConsumer()V
    .locals 4''',
'''.method public registerInputConsumer()V
    .locals 5''')
