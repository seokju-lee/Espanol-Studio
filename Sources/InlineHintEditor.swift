import SwiftUI
import UIKit

// Two identical text layouts: the editable layer stores only the user's text;
// the non-interactive layer draws a transparent prefix and a faint suffix.
// A placeholder alone disappears as soon as the learner starts typing.
struct InlineHintEditor: UIViewRepresentable {
    @Binding var text:String
    var ghost:String
    var enabled:Bool
    var masked:Bool=false

    final class Layout:UIView {
        let editor=UITextView(frame:.zero,textContainer:nil)
        let hint=UITextView(frame:.zero,textContainer:nil)
        var suffix=""
        var masked=false
        override init(frame:CGRect) {
            super.init(frame:frame)
            for view in [hint,editor] {
                view.backgroundColor = .clear
                view.isOpaque=false
                view.isScrollEnabled=false
                view.textContainerInset = .zero
                view.textContainer.lineFragmentPadding=0
                // Identical wrapping keeps a mid-word completion aligned even
                // when the text reaches the right edge of a line.
                view.textContainer.lineBreakMode = .byCharWrapping
                view.textContainer.maximumNumberOfLines=0
                view.clipsToBounds=true
                view.adjustsFontForContentSizeCategory=true
                addSubview(view)
            }
            hint.isEditable=false;hint.isSelectable=false;hint.isUserInteractionEnabled=false
            hint.isAccessibilityElement=false;hint.accessibilityElementsHidden=true
            editor.autocorrectionType = .no
            editor.autocapitalizationType = .none
            editor.spellCheckingType = .no
            editor.smartQuotesType = .no
            editor.smartDashesType = .no
            editor.smartInsertDeleteType = .no
            editor.accessibilityLabel="답안 입력"
            updateFont()
        }
        required init?(coder:NSCoder){fatalError("init(coder:) is not supported")}
        func updateFont(){
            let base=UIFont.preferredFont(forTextStyle:.body,compatibleWith:traitCollection)
            let descriptor=base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
            let font=UIFont(descriptor:descriptor,size:base.pointSize)
            editor.font=font;hint.font=font
            editor.textColor=UIColor(red:0.09,green:0.10,blue:0.18,alpha:1)
            editor.tintColor=UIColor(red:0.29,green:0.30,blue:0.91,alpha:1)
        }
        // A small capsule per missing letter, with a deliberate gap between
        // capsules. One marker remains one grapheme in the matching logic.
        // Render it as an attachment so it wraps with the surrounding text.
        func slotImage(font:UIFont,color:UIColor)->UIImage {
            let size=CGSize(width:max(8,round(font.pointSize*0.58)),height:max(3,round(font.pointSize*0.18)))
            return UIGraphicsImageRenderer(size:size).image{_ in
                color.setFill()
                let gap=max(1.1,font.pointSize*0.10)
                let rect=CGRect(x:gap/2,y:0,width:size.width-gap,height:size.height)
                UIBezierPath(roundedRect:rect,cornerRadius:size.height/2).fill()
            }
        }
        func refreshGhost(){
            let typed=editor.text ?? ""
            let font=editor.font ?? UIFont.preferredFont(forTextStyle:.body)
            let invisible:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:UIColor.clear]
            let tint=UIColor(red:0.36,green:0.30,blue:0.72,alpha:0.58)
            let neutral=UIColor(red:0.09,green:0.10,blue:0.18,alpha:0.34)
            let faint:[NSAttributedString.Key:Any]=[.font:font,.foregroundColor:masked ? tint:neutral]
            let display=NSMutableAttributedString(string:typed,attributes:invisible)
            if masked && !suffix.isEmpty {
                let image=slotImage(font:font,color:tint.withAlphaComponent(0.48))
                let chunks=suffix.components(separatedBy:String(studyBlank))
                for (index,chunk) in chunks.enumerated() {
                    if !chunk.isEmpty {display.append(NSAttributedString(string:chunk,attributes:faint))}
                    if index<chunks.count-1 {
                        let attachment=NSTextAttachment()
                        attachment.image=image
                        attachment.bounds=CGRect(x:0,y:0,width:image.size.width,height:image.size.height)
                        let run=NSMutableAttributedString(attributedString:NSAttributedString(attachment:attachment))
                        run.addAttribute(.font,value:font,range:NSRange(location:0,length:run.length))
                        display.append(run)
                    }
                }
            } else {
                display.append(NSAttributedString(string:typed.isEmpty && suffix.isEmpty ? "답안 입력":suffix,attributes:faint))
            }
            hint.attributedText=display
            invalidateIntrinsicContentSize();setNeedsLayout()
        }
        override func layoutSubviews(){super.layoutSubviews();hint.frame=bounds;editor.frame=bounds}
        func fittingHeight(width:CGFloat)->CGFloat {
            let w=max(1,width)
            let size=CGSize(width:w,height:CGFloat.greatestFiniteMagnitude)
            return max(28,ceil(max(hint.sizeThatFits(size).height,editor.sizeThatFits(size).height)))
        }
        override var intrinsicContentSize:CGSize {
            CGSize(width:UIView.noIntrinsicMetric,height:fittingHeight(width:bounds.width>0 ? bounds.width:300))
        }
    }
    final class Coordinator:NSObject,UITextViewDelegate {
        var parent:InlineHintEditor
        init(_ parent:InlineHintEditor){self.parent=parent}
        func textViewDidChange(_ textView:UITextView){
            let value=textView.text ?? ""
            if parent.text != value {parent.text=value}
        }
    }
    func makeCoordinator()->Coordinator {Coordinator(self)}
    func makeUIView(context:Context)->Layout {
        let view=Layout(frame:.zero)
        view.editor.delegate=context.coordinator
        view.editor.text=text;view.editor.isEditable=enabled
        view.suffix=ghost;view.masked=masked;view.refreshGhost()
        return view
    }
    func updateUIView(_ view:Layout,context:Context){
        context.coordinator.parent=self
        // A hint tap must not reset the selection, end editing or overwrite
        // text being composed with an input method.
        if view.editor.text != text && view.editor.markedTextRange == nil {
            let old=view.editor.selectedRange
            view.editor.text=text
            let count=(text as NSString).length
            let location=min(old.location,count)
            view.editor.selectedRange=NSRange(location:location,length:min(old.length,count-location))
        }
        if view.editor.isEditable != enabled {view.editor.isEditable=enabled}
        view.updateFont();view.suffix=ghost;view.masked=masked;view.refreshGhost()
    }
    func sizeThatFits(_ proposal:ProposedViewSize,uiView:Layout,context:Context)->CGSize? {
        guard let width=proposal.width,width.isFinite,width>0 else{return nil}
        return CGSize(width:width,height:uiView.fittingHeight(width:width))
    }
}

// Match the same rounded-slot style in non-editable speaking hints.
struct StudyHintPreview:View {
    let ghost:String
    let masked:Bool
    var body:some View {
        InlineHintEditor(text:.constant(""),ghost:ghost,enabled:false,masked:masked)
            .frame(maxWidth:.infinity,alignment:.leading)
            .allowsHitTesting(false)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel(masked ? ghost.replacingOccurrences(of:String(studyBlank),with:" 빈칸 "):ghost)
    }
}
